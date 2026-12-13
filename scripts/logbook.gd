extends RefCounted
## The local crew shares one logbook. Only finished duels with human players
## count. A rematch, a pause and the automatic cinema mode cannot farm medals.
const Battle:=preload("res://scripts/battle.gd")
const KEYS:=["wins","rum","ducks","escape","ram","hits"]
const GOALS:=[1,3,2,1,18,40]
const TITLES:=["Kapitein","Vatvol","Eendenhoeder","Gladde paling","Houtworm","Scherpschutter"]
const TIPS:=["Win een duel","Verzamel rum","Red eenden","Ontsnap aan de Kraken","Ramschade in één duel","Raak het andere schip"]
var stats:Array[int]=[0,0,0,0,0,0]
var games:=0
var recent:Array[String]=[]

func restore(file:ConfigFile) -> void:
    games=maxi(0,int(file.get_value("logbook","games",0)))
    for i in KEYS.size():
        stats[i]=maxi(0,int(file.get_value("logbook",KEYS[i],0)))

func store(file:ConfigFile) -> void:
    file.set_value("logbook","games",games)
    for i in KEYS.size():file.set_value("logbook",KEYS[i],stats[i])

func earned() -> int:
    var count:=0
    for i in KEYS.size():
        if stats[i]>=GOALS[i]:count+=1
    return count

func record(b:Battle) -> void:
    recent.clear()
    if b.mode==Battle.Mode.WATCH or b.loser<0:return
    var before:=stats.duplicate()
    games+=1
    for i in 2:
        if not b.human(i):continue
        if b.loser==1-i:stats[0]+=1
        stats[1]+=b.loot.rum[i]
        stats[2]+=b.loot.ducks[i]
        stats[3]+=b.escaped[i]
        stats[4]=maxi(stats[4],b.ram_damage[i])
        stats[5]+=b.total_hits[i]
    for i in KEYS.size():
        if stats[i]>=GOALS[i] and before[i]<GOALS[i]:recent.append(TITLES[i])
