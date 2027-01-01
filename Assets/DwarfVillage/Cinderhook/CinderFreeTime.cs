using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    bool Away(int i)=>leisure!=null&&leisure[i].trip!=null;
    bool Open(int i,Junction j,out bool reverse){
        reverse=false;
        if(j.duty){
            if(!j.duty.enabled)return false;
            if(j.bench)return true;
            return (j.choices.Length>0&&
                (posts[i].root.position-((CinderWalker)j.duty).trail[j.first]).sqrMagnitude<.012f);
        }
        float at,start;
        if(j.shift){
            if(j.shift.Home||j.shift.Outside||j.shift.AtSupper)return false;
            reverse=!j.shift.WantsHome(town.Hour);
            at=j.shift.Distance;
            start=j.shift.JoinDistance(reverse?j.last:j.first);
        }else{
            var a=folk[i];
            if(a.working||a.lie>.001f||a.distance>.01f||a.delay>0||a.offset.sqrMagnitude>.027f)return false;
            reverse=OnDuty(a,period);
            at=a.travel;
            start=a.stairs[reverse?j.last:j.first];
        }
        return Abs(at-start)<.128f;
    }
    void Request(int i,bool leave){
        Junction j=leisure[i];
        j.outingRequested=leave;
        if(j.shift)j.shift.outingRequested=leave;
    }
    void ResetFreeHour(){
        if(leisure==null)return;
        foreach(var j in leisure)if(j.outingRequested){
            j.outingRequested=false;
            if(j.shift)j.shift.outingRequested=false;
        }
        nextFreeHour=seconds+19;
    }
    // A settled resident can head out even when the player spends a long
    // time in one period. Re-use the existing stairs and doorway animation.
    void DayOff(){
        nextFreeHour=seconds+14+dice.Next(13);
        int start=dice.Next(posts.Length);
        for(int k=0;k<posts.Length;k++){
            int i=(k+start)%posts.Length;
            Junction j=leisure[i];
            if(j.trip!=null||j.duty||j.outingRequested||j.next>seconds||posts[i].occupant.cooldown>seconds)continue;
            if(j.shift){
                if(!j.shift.Home||!j.shift.WantsHome(town.Hour)||j.shift.AtSupper)continue;
            }else{
                var a=folk[i];
                if(OnDuty(a,period)||a.travel<a.stairs[^1]-.01f||a.lie>0||a.delay>0)continue;
            }
            bool guest=false;
            foreach(var t in trips)if(t.slot>=0&&t.path.kind==Pastime.Visit&&t.path.host==i)guest=true;
            if(guest)continue;
            Request(i,true);return;
        }
    }
    void FreeTime(float dt){
        Trip spare=null;
        foreach(var t in trips){
            if(t.slot>=0)Travel(t,dt);
            if(t.slot<0)spare=t;
        }
        if(spare!=null&&!town.Resting&&period!=3&&seconds>nextFreeHour)DayOff();
        for(int i=0;i<leisure.Length;i++){
            Junction j=leisure[i];
            if(j.outingRequested){
                if(j.shift&&j.shift.Outside){Request(i,false);continue;}
                float d=j.shift?j.shift.Distance-j.shift.JoinDistance(j.first):folk[i].travel-folk[i].stairs[j.first];
                if(d>.10f)continue;
                Request(i,false);
                if(spare!=null&&!town.Resting&&Choose(i,false,out var free)){
                    StartTrip(spare,i,free,false);spare=null;
                }else j.next=seconds+30;
            }
        }
        if(spare==null||town.Resting||seconds<nextDeparture)return;
        for(int i=0;i<leisure.Length;i++){
            var j=leisure[i];var who=posts[i].occupant;
            if(j.trip!=null||j.outingRequested||seconds<j.next||seconds<who.cooldown||!Open(i,j,out bool reverse))continue;
            // Commutes are more likely to include a stop after work. Do not
            // give a new random roll on every frame at the junction.
            j.next=seconds+(j.duty?8:14);
            if(dice.NextDouble()>(j.duty?.87f:reverse?.13f:.89f))continue;
            if(Choose(i,reverse,out var plan)){
                StartTrip(spare,i,plan,reverse);
                nextDeparture=seconds+.87f;
                break;
            }
        }
    }
    bool Choose(int i,bool reverse,out Outing chosen){
        var who=posts[i].occupant;
        float total=0;
        chosen=default;
        var p=posts[i].root.position;
        for(int k=0;k<posts.Length;k++)if(i!=k&&(p-posts[k].root.position).sqrMagnitude<.61f)return false;
        bool homeward=!reverse;
        foreach(var o in leisure[i].choices){
            if(taken[o.destination]!=null||o.kind==Pastime.Shop&&period==3)continue;
            // Prefer nearby hosts who are home. No visiting one's own house.
            bool visit=o.kind==Pastime.Visit;
            if(visit&&leisure[o.host].outingRequested)continue;
            if(visit&&!(o.host<folk.Length?folk[o.host].travel>=folk[o.host].stairs[^1]-.02f:leisure[o.host].shift.Home))continue;
            if(o.kind==Pastime.Detour&&!homeward)continue;
            float affinity=(int)o.kind==(int)who.temper?3.8f:1;
            if(o.kind==Pastime.Inn)affinity*=period>=2?3.2f:.74f;
            if(o.kind==Pastime.Shop)affinity*=period==1?2.1f:1;
            if(o.kind==Pastime.Detour)affinity*=1.2f;
            if(o.kind==Pastime.Visit)affinity*=1.1f+who.sociability;
            if(o.kind==Pastime.Square&&period==3)affinity*=.45f;
            int bit=1<<(int)o.kind;
            if((who.tried&bit)!=0)affinity*=.10f;
            else if((who.tried|bit)==63)affinity*=1.6f;
            if(who.last==(int)o.kind)affinity*=.22f;
            float cost=1+o.metres*.025f;
            float w=affinity/(cost*cost);
            total+=w;
            if(dice.NextDouble()*total<w)chosen=o;
        }
        return total>0;
    }
    void StartTrip(Trip t,int i,Outing o,bool reverse){
        Junction j=leisure[i];var actor=posts[i];
        j.trip=t;t.slot=i;t.period=period;
        taken[o.destination]=t;
        Unpack(t,o);
        t.sign=reverse?-1:1;
        t.progress=reverse?t.length:0;t.cursor=reverse?o.count-2:0;
        t.side=V.zero;t.phase=t.idle=t.wait=t.sample=t.pace=t.retreat=0;
        t.seat=actor.root.position;t.facing=actor.root.rotation;
        t.arrived=t.returning=t.cutShort=false;
        var person=actor.occupant;
        t.speed=person.speed;
        t.duration=(o.kind switch{Pastime.Square=>10,Pastime.Inn=>7,Pastime.Visit=>6,Pastime.Shop=>4,Pastime.Stroll=>3,_=>1})*person.patience;
        if(j.shift)j.shift.onBreak=true;
        else if(j.duty){j.duty.enabled=false;Show(j.handProp,false);}
        else{
            var a=folk[i];a.working=false;a.offset=V.zero;Show(a.tool,false);
            if(i==16)Show(bag,false);
        }
    }
    // On a crowded doorstep, a nearby point on the same home lane may
    // already be underfoot. Do not wait for an occupied exact join point.
    bool RejoinHome(Trip t,V pos){
        if(t.slot>=folk.Length)return false;
        var home=folk[t.slot];
        var j=leisure[t.slot];
        int join=t.sign<0?j.first:j.last,best=-1;
        float gap=.36f;
        for(int k=1;k<home.home.Length-1;k++){
            if(Abs(home.stairs[k]-home.stairs[join])>1.65f)continue;
            V d=pos-home.home[k];
            if(Abs(d.y)>.095f||d.sqrMagnitude>=gap)continue;
            best=k;gap=d.sqrMagnitude;
        }
        if(best<0)return false;
        FinishTrip(t);
        home.travel=home.stairs[best];
        home.offset=pos-home.home[best];home.offset.y=0;
        return true;
    }
    void FinishTrip(Trip t){
        int i=t.slot;
        var j=leisure[i];
        var actor=posts[i];
        bool atStart=t.sign<0;
        int sample=atStart?j.first:j.last;
        if(j.shift)j.shift.Resume(sample);
        else if(j.duty){
            actor.root.SetPositionAndRotation(t.seat,t.facing);
            if(j.bench)for(int n=0;n<2;n++){
                var leg=actor.parts[5+n].transform;
                var boot=actor.parts[7+n].transform;
                leg.localRotation=Quaternion.Euler(-74,0,n==0?-6:6);
                boot.localPosition=-Y*.163f;boot.localRotation=Quaternion.Euler(81,0,0);
            }
            j.duty.enabled=true;Show(j.handProp,true);
        }else{
            var a=folk[i];a.travel=a.stairs[sample];a.pace=0;
        }
        Show(t.mug,false);Show(t.coin,false);
        if(taken[t.path.destination]==t)taken[t.path.destination]=null;
        j.next=seconds+(j.duty?41:23)+(i%6)*4;
        actor.occupant.cooldown=seconds+17;
        j.trip=null;t.slot=-1;
    }

    void Travel(Trip t,float dt){
        var tr=posts[t.slot].root;
        var plan=t.path;
        bool skip=town.Resting||period!=t.period;
        if(!t.returning&&!t.arrived&&plan.kind==Pastime.Visit&&
           (Away(plan.host)||leisure[plan.host].outingRequested))skip=true;
        if(skip&&!t.returning){
            t.sign=t.progress<t.length*.5f?-1:1;
            t.arrived=false;t.returning=t.cutShort=true;
        }
        float tick=dt*(town.Resting?town.SkipRate:skip?1.38f:1);
        var target=t.returning?(t.sign>0?t.length:0):t.distance[plan.stop];
        float room=Abs(target-t.progress);
        V old=tr.position;
        // Release the destination once outside the doorway. Long return
        // routes should not keep an empty tavern reserved for one person.
        if(t.returning&&taken[plan.destination]==t&&(old-t.points[plan.stop]).sqrMagnitude>12.25f)
            taken[plan.destination]=null;
        if(t.arrived){
            V stop=t.points[plan.stop];
            ClearWay(t,ref stop,tr.forward,tick,0);
            tr.position=stop;
            t.idle+=tick;
            t.pace=MoveTowards(t.pace,0,tick*6);
            tr.rotation=Quaternion.RotateTowards(tr.rotation,Turn(plan.yaw),tick*255);
            if(t.idle>=t.duration){t.returning=true;t.arrived=false;}
        }else{
            // Head-on in a single-file passage: only one walker backs up.
            // Keep looking towards the other resident while giving way.
            if(t.wait>.58f&&t.returning&&t.retreat<=0){
                foreach(var other in trips){
                    if(other.slot<0||other.slot>=t.slot||!other.returning||other.wait<.25f)continue;
                    if((posts[other.slot].root.position-old).sqrMagnitude>1.49f)continue;
                    t.retreat=1.86f;
                    break;
                }
                // A vendor and two customers can also meet at a bottleneck.
                // Back along the actual route to let that queue move first.
                if(t.retreat<=0&&t.wait>1.7f&&room>.55f)
                    t.retreat=1.35f+.12f*(t.slot%4);
            }
            bool backing=t.retreat>0;
            if(backing)t.retreat=Max(0,t.retreat-tick);
            V f=SampleTrip(t,t.progress+.25f*t.sign)-SampleTrip(t,t.progress-.25f*t.sign);
            f.y=0; f.Normalize();
            if(f.sqrMagnitude>.1f)tr.rotation=Quaternion.RotateTowards(tr.rotation,Quaternion.LookRotation(f),tick*365);
            float speed=t.speed*Clamp01(.6f+V.Dot(tr.forward,f))*Clamp01(.25f+room*2);
            if(backing)f=-f;
            float step=backing?Clamp(t.progress-t.sign*tick*.89f,0,t.length):MoveTowards(t.progress,target,tick*speed);
            V point=SampleTrip(t,step);
            bool seat=leisure[t.slot].bench&&(step<1.3f||step>t.length-1.3f);
            if(ClearWay(t,ref point,f,tick,room,seat))t.progress=step;
            else if(t.wait>2.25f&&!t.returning){
                t.sign=-t.sign;t.returning=t.cutShort=true;t.wait=0;
            }
            tr.position=point;
            if(t.returning&&t.wait>1.25f&&room<.55f&&RejoinHome(t,point))return;
            V delta=point-old;
            float ds=delta.magnitude;
            t.phase+=ds*(backing?-12.6f:12.6f)/tr.localScale.x;
            t.pace=MoveTowards(t.pace,Clamp01(ds/Max(.001f,tick)),tick*8);
            if(Abs(t.progress-target)<.001f){
                if(t.returning){FinishTrip(t);return;}
                t.arrived=true;
                var who=posts[t.slot].occupant;
                who.last=(int)t.path.kind;
                who.tried|=1<<who.last;
                if(who.tried==63)who.tried=0;
            }
        }
        t.sample+=dt;
        if(t.sample>.075f||(focus-tr.position).sqrMagnitude<625){
            FreePose(t);t.sample=0;
        }
    }
}
