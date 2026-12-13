extends RefCounted
## Each face has its own reaction timer. Jokes share a longer cooldown so
## the captain never reads out every hit of a three-ball broadside.
const Battle:=preload("res://scripts/battle.gd")
const Sound:=preload("res://scripts/sound.gd")
const Loot:=Battle.Loot
enum Mood { WINK, LAUGH, GASP }
const HITS:=[
    ["Ziezo. Een patrijspoort!","Frisse lucht benedendeks.","Kijk, ik kan óók mikken!","Ha! Recht in de soep!","Vond je dat een schot? Ik wel!"],
    ["Zo. Nu past je hoed erdoor.","Je verf bladdert een beetje.","Een gat met uitzicht op zee!","Eén pakje, netjes bezorgd.","Die plank zat toch al los."]]
const HURT:=[
    ["M’n goeie onderbroek!","Dat was m’n lunch!","Wie liet de zee naar binnen?","Ik had nét gedweild!","M’n andere oog zag ’m wel."],
    ["Blijf van m’n veren af!","Daar stond mijn badkuip!","Is er een timmerman aan dek?","Nu tocht het in de kajuit.","Zeg, ik woon hier hoor!"]]
const RUM:=[
    ["Ha! Daar is m’n ontbijt.","Hik! Wie wiebelt er zo?","Proost op m’n houten been!","Ik proef een vleugje… zee.","Nu zie ik twee Zora’s!"],
    ["Een vat vol goede ideeën!","Eén slok voor de stuurman!","Die is van een goed vaarjaar.","Met ijs, graag. Hik!","Proost, rooie rakker!"]]
const GRAB:=[
    ["Ho! Niet onder m’n oksels!","Bram staat niet op het menu!","Acht armen. En ik moet sturen!","Los! Ik ben taai!"],
    ["Handen thuis. Alle acht!","Knuffelen doen we aan wal!","Ik ben géén inktvisring!","Hé! Daar zit m’n roer!"]]
const FREED:=[
    ["Dat scheelde een snorhaar.","Ik ruik naar calamari.","Ik heb hem gekieteld!"],
    ["Zo. Wie wil er sushi?","Die heeft z’n lesje geleerd.","En blijf van m’n schip af!"]]
const BUMP:=[
    ["De rem zit aan de wál!","Sorry, mist! Heel plaatselijk.","Ik klopte toch netjes aan?"],
    ["Dát bedoel ik met aanmeren!","Pardon. Smalle oceaan.","Je lag op m’n parkeerplek!"]]
const QUACK:=[
    ["Hé! De admiraal is er!","Wie heeft er brood bij zich?","Alle eendjes varen mee!","Een eend met zeebenen!"],
    ["Reparatiedienst Kwak!","Ze noemen me nu mama.","Stuurboord, snavels vooruit!","Mijn escorte is er."]]
const KO:=[
    ["Zo, nu eerst de afwas.","Ik had het zelf niet verwacht.","M’n papegaai deed de navigatie."],
    ["Ik zal je hoed wel terugsturen.","Zeg maar dat het stormde.","De verliezer mag dweilen."]]
const BIRD_LINES:=[
    "Stuurboord! Nee, ánder stuurboord!",
    "Wie is hier nou de papegaai?",
    "Schip ahoy! Schip ahoy! Sorry.",
    "Wie zet er nou een stuur op een ton?",
    "Ik lust geen crackers. Ik wil een schip.",
    "De kapitein kan niet zwemmen. Ssst!",
    "Acht armen en nóg geen afwas gedaan!",
    "Land in zicht! O nee. Een kurk.",
    "Ik tel twee schepen en drie stuurmannen.",
    "Bram draagt z’n ooglapje in bad.",
    "Zora kamt haar haar met een anker.",
    "De schat ligt onder de… Wat was de vraag?"]
var b:Battle
var audio:Sound
var rng:=RandomNumberGenerator.new()
var look:Array[int]=[0,0]
var face_t:Array[float]=[0.,0.]
var line:Array[String]=["",""]
var line_t:Array[float]=[0.,0.]
var previous_hits:Array[int]=[0,0]
var previous_ram:Array[int]=[0,0]
var previous_escape:Array[int]=[0,0]
var last_index:Dictionary={}
var delay:=0.
var after_hiccup:Array[float]=[0.,0.]
var shown:=true
var winner_line:=""
var bird_index:=-1
var bird_left:=0.
var bird_gag:=0
var quiet:=false

func prepare(state:Battle,sound:Sound) -> void:
    b=state
    audio=sound
    b.loot.collected.connect(prize)
    b.loot.appeared.connect(announce)
    b.beast.grabbed.connect(caught)

func reset(seed_number:int) -> void:
    rng.seed=seed_number^0x2a212
    line.fill("")
    line_t.fill(0.)
    face_t.fill(0.)
    look.fill(Mood.WINK)
    after_hiccup.fill(0.)
    previous_hits.fill(0)
    previous_ram.fill(0)
    previous_escape.fill(0)
    delay=2.2
    winner_line=""
    quiet=false
    bird_left=0.

func phrase(list:Array,team:int) -> String:
    var rows:Array=list[team]
    var key:String=rows[0]
    var k:=rng.randi_range(0,rows.size()-1)
    if last_index.get(key,-1)==k:k=(k+1)%rows.size()
    last_index[key]=k
    return rows[k]

func pose(i:int,face:int,duration:float) -> void:
    look[i]=face
    face_t[i]=duration

func talk(i:int,msg:String,face:int,speech:="",span:=2.8) -> void:
    pose(i,face,span*.78)
    if not shown or quiet:return
    line[i]=msg
    line_t[i]=span
    if not speech.is_empty():audio.say(i,speech)
    delay=span+1.6

func greet() -> void:
    if shown and not quiet:audio.say(rng.randi_range(0,1),"ahoi")

func announce(kind:int) -> void:
    if kind==Loot.Kind.RUM and b.loot.round_no==1:
        talk(b.team_for(0),"Pak de rum! Dan laden we sneller.",Mood.WINK,"",2.4)
    elif kind==Loot.Kind.DUCKLING and b.loot.round_no==2:
        talk(b.solo_team if b.mode==Battle.Mode.SOLO else 1,"Die eend repareert je schip!",Mood.WINK,"",2.48)

func prize(i:int,kind:int,value:int) -> void:
    if kind==Loot.Kind.RUM:
        talk(i,phrase(RUM,i),Mood.LAUGH)
        after_hiccup[i]=.79
    else:
        talk(i,phrase(QUACK,i) if value>0 else "Kwak! Iedereen aan boord!",Mood.LAUGH)

func caught(i:int) -> void:
    talk(i,phrase(GRAB,i),Mood.GASP)
    pose(1-i,Mood.GASP,1.3)

func result(loser:int) -> void:
    winner_line="De zee wint. Alweer." if loser==2 else phrase(KO,1-loser)

func tick(dt:float) -> void:
    delay-=dt
    for i in 2:
        face_t[i]=maxf(0.,face_t[i]-dt)
        line_t[i]=maxf(0.,line_t[i]-dt)
        if face_t[i]<=0.:look[i]=Mood.WINK
        if after_hiccup[i]>0.:
            after_hiccup[i]-=dt
            if after_hiccup[i]<=0. and shown and not quiet:audio.say(i,"hik")
        if b.escaped[i]>previous_escape[i]:
            previous_escape[i]=b.escaped[i]
            talk(i,phrase(FREED,i),Mood.LAUGH,"lach")
        if b.ram_damage[i]>previous_ram[i]:
            previous_ram[i]=b.ram_damage[i]
            if line_t[i]<.63:talk(i,phrase(BUMP,i),Mood.LAUGH,"lach")
            pose(1-i,Mood.GASP,1.39)
        if b.total_hits[i]>previous_hits[i]:
            previous_hits[i]=b.total_hits[i]
            if line_t[1-i]<=0.:pose(1-i,Mood.GASP,.91)
            if line_t[i]<=0. and look[i]!=Mood.GASP:pose(i,Mood.LAUGH,.78)
            if delay<=0. and b.beast.phase==Battle.Beast.Stage.DEEP:
                # The victim gets the punchline more often than the attacker.
                if rng.randf()<.56:talk(1-i,phrase(HURT,1-i),Mood.GASP)
                else:talk(i,phrase(HITS,i),Mood.LAUGH,"lach")
                delay=rng.randf_range(5.8,8.9)
        if b.ships[i].trapped:pose(i,Mood.GASP,.38)

func squawk() -> void:
    bird_index=(bird_index+1)%BIRD_LINES.size()
    bird_left=4.26
    bird_gag+=1
    if audio.voices:audio.ui("kwak" if bird_gag%5==0 else "koko")
