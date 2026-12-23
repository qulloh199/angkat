import json,uuid,datetime as D,sys
now=D.datetime.now(D.timezone.utc);S=[]
def a(e,days,rows,mins=60,**k):
    for i,(w,r) in enumerate(rows):
        t=now-D.timedelta(days=days,minutes=mins-i*3)
        S.append(dict(id=str(uuid.uuid4()).upper(),exerciseID=e,date=t.strftime("%Y-%m-%dT%H:%M:%SZ"),weightKg=w,reps=r,seconds=k.get("s",0),level=k.get("l",0)))
for d,w in [(31,25),(24,30),(17,35),(10,35),(3,40)]: a("chest-press-machine",d,[(w-5,12),(w,12),(w,12)])
a("chest-press-machine",0,[(45,8),(45,8)],5)
for d,w in [(12,40),(5,45),(3,45)]: a("lat-pulldown",d,[(w,12),(w,10)])
for d,w in [(9,60),(5,72.5)]: a("barbell-bench-press",d,[(w,8),(w,6)])
a("seated-cable-row",3,[(42.5,9)]);a("dumbbell-lateral-raise",5,[(8,15)]);a("plank",9,[(0,0)],s=75);a("treadmill",3,[(0,0)],s=1500,l=6.5);a("assisted-pull-up",5,[(20,12)]);a("pull-up",9,[(0,7)])
json.dump(dict(version=1,customs=[],sets=S,meta={"chest-press-machine":dict(favorite=True,note="Kursi 4, pegangan tengah")},unit="kg",repGoal=12),open(sys.argv[1],"w"))
