extends Node
## Cues are supplied locally. The two ambient beds have no loop gaps.
const MUSIC:=preload("res://audio/tij.ogg")
const WIND:=preload("res://audio/ocean.ogg")
const CUES:={
    "shot":preload("res://audio/shot.wav"),"impact":preload("res://audio/impact.wav"),
    "splash":preload("res://audio/splash.wav"),"surge":preload("res://audio/surge.wav"),
    "growl":preload("res://audio/growl.wav"),"screech":preload("res://audio/screech.wav"),
    "wreck":preload("res://audio/wreck.wav"),"strain":preload("res://audio/strain.wav"),
    "bell":preload("res://audio/bell.wav"),"victory":preload("res://audio/victory.wav"),
    "tap":preload("res://audio/tap.wav"),"select":preload("res://audio/select.wav"),
    "escape":preload("res://audio/escape.wav")
}
var music:=AudioStreamPlayer.new()
var ocean:=AudioStreamPlayer.new()
var rng:=RandomNumberGenerator.new()
var muted:=false
var score_on:=true
var paused:=false
var last_strain:=0.
var playlist:Array[AudioStreamPlayer3D]=[]
var cursor:=0
var no_audio:=false

func _ready() -> void:
    no_audio=DisplayServer.get_name()=="headless"
    if no_audio:
        music.free()
        ocean.free()
        return
    rng.randomize()
    var limit:=AudioEffectLimiter.new()
    limit.ceiling_db=-1.85
    limit.threshold_db=-1.85
    AudioServer.add_bus_effect(0,limit)
    for player in [music,ocean]:
        add_child(player)
        player.stream=MUSIC if player==music else WIND
        player.stream.loop=true
        player.volume_db=-38.
        player.play()
    for i in 20:
        var channel:=AudioStreamPlayer3D.new()
        add_child(channel)
        channel.unit_size=28.
        channel.max_distance=143.
        channel.max_db=-3.7
        channel.panning_strength=.87
        playlist.append(channel)

func spatial(cue:String,p:Vector3) -> void:
    if muted or no_audio:return
    if cue in ["bell","escape","victory"]:
        ui(cue)
        return
    var voice:=playlist[cursor]
    cursor=(cursor+1)%playlist.size()
    voice.stop()
    voice.stream=CUES[cue]
    voice.position=p
    voice.volume_db={"shot":-12.5,"growl":-6.1,"splash":-11.,"screech":-11.,"strain":-14.,"wreck":-6.4,"impact":-11.2}.get(cue,-8.7)
    voice.pitch_scale=rng.randf_range(.89,1.12)
    voice.play()

func ui(cue:String) -> void:
    if muted or no_audio:return
    var player:=AudioStreamPlayer.new()
    add_child(player)
    player.stream=CUES[cue]
    player.volume_db=-15. if cue=="tap" else -9.
    player.finished.connect(player.queue_free)
    player.play()

func freeze(value:bool) -> void:
    paused=value
    for v in playlist:
        if v.playing or v.stream_paused:v.stream_paused=paused

func silence(value:bool) -> void:
    muted=value
    AudioServer.set_bus_mute(0,value)

func step(dt:float,mood:float,playing:bool,where:Vector3) -> void:
    if no_audio:return
    var db:=-14.4 if playing else -18.
    if mood>.21:db-=5.8
    if paused:db-=9.
    if not score_on:db=-80.
    music.volume_db=move_toward(music.volume_db,db,dt*38.)
    ocean.volume_db=move_toward(ocean.volume_db,-24. if paused else -16.+mood*3.2,dt*15.)
    last_strain-=dt
    if not paused and playing and last_strain<0.:
        last_strain=rng.randf_range(7.,15.)
        spatial("strain",where)

func shutdown() -> void:
    if no_audio:return
    for player in get_children():
        player.stream_paused=false
        player.stop()
        player.stream=null
    no_audio=true
