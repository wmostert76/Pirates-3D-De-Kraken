extends Node
## A small band with a separate mix for the tavern, the duel and the Kraken.
## Music and surf have independent levels. The global mute also covers voices.
const TUNES:=[
    preload("res://audio/scheve_ton.ogg"), preload("res://audio/alle_hens.ogg"),
    preload("res://audio/acht_armen.ogg"), preload("res://audio/tij.ogg")]
const TITLES:=["De Scheve Ton","Alle hens","Acht armen","Het tij"]
const WIND:=preload("res://audio/ocean.ogg")
const CUES:={
    "shot":preload("res://audio/shot.wav"),"impact":preload("res://audio/impact.wav"),
    "splash":preload("res://audio/splash.wav"),"surge":preload("res://audio/surge.wav"),
    "growl":preload("res://audio/growl.wav"),"screech":preload("res://audio/screech.wav"),
    "wreck":preload("res://audio/wreck.wav"),"strain":preload("res://audio/strain.wav"),
    "bell":preload("res://audio/bell.wav"),"victory":preload("res://audio/victory.wav"),
    "tap":preload("res://audio/tap.wav"),"select":preload("res://audio/select.wav"),
    "escape":preload("res://audio/escape.wav"),"plop":preload("res://audio/plop.wav"),
    "kwak":preload("res://audio/kwak.wav"),"koko":preload("res://audio/koko.wav"),
    "buit":preload("res://audio/buit.wav"),
    "bram_lach":preload("res://audio/bram_lach.wav"),"zora_lach":preload("res://audio/zora_lach.wav"),
    "bram_ahoi":preload("res://audio/bram_ahoi.wav"),"zora_ahoi":preload("res://audio/zora_ahoi.wav"),
    "bram_hik":preload("res://audio/bram_hik.wav"),"zora_hik":preload("res://audio/zora_hik.wav")
}
var band:Array[AudioStreamPlayer]=[]
var ocean:=AudioStreamPlayer.new()
var rng:=RandomNumberGenerator.new()
var muted:=false
var score_on:=true
var level:=8
var tune:=-1  # -1 lets the action pick the track
var active:=-1
var voices:=true
var paused:=false
var last_strain:=0.
var playlist:Array[AudioStreamPlayer3D]=[]
var cursor:=0
var no_audio:=false
var amplitudes:Array[float]=[0.,0.,0.,0.]
var position_in_song:Array[float]=[0.,0.,0.,0.]
var voice_delay:=0.
var ducking:=0.
var volume:=0.
var limiter:AudioEffectLimiter

func _ready() -> void:
    no_audio=DisplayServer.get_name()=="headless"
    if no_audio:
        ocean.free()
        return
    rng.randomize()
    limiter=AudioEffectLimiter.new()
    limiter.ceiling_db=-1.85
    limiter.threshold_db=-1.85
    AudioServer.add_bus_effect(0,limiter)
    for song:AudioStreamOggVorbis in TUNES:
        var channel:=AudioStreamPlayer.new()
        add_child(channel)
        song.loop=true
        channel.stream=song
        channel.volume_db=-80.
        band.append(channel)
    add_child(ocean)
    ocean.stream=WIND
    ocean.stream.loop=true
    ocean.volume_db=-38.
    ocean.play()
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
    if cue in ["bell","escape","victory","kwak","plop","buit"]:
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
    player.volume_db={"tap":-15.,"kwak":-10.5,"koko":-13.,"plop":-5.,"buit":-10.}.get(cue,-9.)
    player.finished.connect(player.queue_free)
    player.play()

func say(team:int,kind:String) -> void:
    if muted or no_audio or not voices or paused or voice_delay>0.:return
    var player:=AudioStreamPlayer.new()
    add_child(player)
    var id:=("bram_" if team==0 else "zora_")+kind
    player.stream=CUES[id]
    player.pitch_scale=rng.randf_range(.96,1.065)
    player.volume_db=-8.8
    player.finished.connect(player.queue_free)
    player.play()
    voice_delay=2.65
    ducking=player.stream.get_length()

func freeze(value:bool) -> void:
    paused=value
    for v in playlist:
        if v.playing or v.stream_paused:v.stream_paused=paused

func silence(value:bool) -> void:
    muted=value
    AudioServer.set_bus_mute(0,value)

func adjust_level(amount:int) -> void:
    level=clampi(level+amount,0,10)
    score_on=level>0

func toggle_music() -> void:
    score_on=not score_on
    if score_on and level==0:level=8

func _mix(dt:float,mood:float,playing:bool) -> void:
    if not paused or active<0:
        active=tune if tune>=0 else (2 if mood>.21 else 1) if playing else 0
    elif tune>=0:active=tune
    if no_audio:return
    # Equal power crossfade. Resume the jig after an encounter so the same
    # opening bar doesn't come back every time a tentacle goes under.
    var db:=-2.2-2.16*(10-level)
    if active==0:db-=1.1
    if active==2:db-=1.6
    if paused:db-=7.
    if ducking>0.:db-=2.2
    var goal:=db_to_linear(db) if score_on and level>0 else 0.
    volume=move_toward(volume,goal,dt*2.7)
    for i in band.size():
        var src:=band[i]
        amplitudes[i]=move_toward(amplitudes[i],1. if i==active else 0.,dt*1.63)
        var gain:=sqrt(amplitudes[i])*volume
        if gain<=.0001:
            if src.playing:
                position_in_song[i]=src.get_playback_position()
                src.stop()
            continue
        src.volume_db=linear_to_db(gain)
        if not src.playing:src.play(fmod(position_in_song[i],src.stream.get_length()))

func step(dt:float,mood:float,playing:bool,where:Vector3) -> void:
    voice_delay=maxf(0.,voice_delay-dt)
    ducking=maxf(0.,ducking-dt)
    _mix(dt,mood,playing)
    if no_audio:return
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
    for i in AudioServer.get_bus_effect_count(0):
        if AudioServer.get_bus_effect(0,i)==limiter:
            AudioServer.remove_bus_effect(0,i)
            break
    no_audio=true
