using System;
using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

// One clock for both sides of each exchange. Routes and floor heights are
// baked in the editor. At a change of shift, finish walking back to the
// beginning of the work lane before taking the path through the doorway.
public sealed partial class CinderCompany : MonoBehaviour {
    [Serializable] public class Neighbour {
        public Transform root,body,head,eyes,left,right,tool;
        public Transform[] legs,boots;
        public V[] lane,home;
        public float yaw,indoors,speed;
        public int house,opening,closing;
        [NonSerialized] public float distance,travel,phase,pace,gaze,delay,greeting,cooldown;
        [NonSerialized] public V offset;
        [NonSerialized] public bool working;
        [NonSerialized] public float[] lengths,stairs,main;
        [NonSerialized] public V[] track;
        [NonSerialized] public float alarm,lie,poseTime,brace;
        public V Palm(bool rightHand=true)=>(rightHand?right:left).TransformPoint(0,-.136f,.013f);
        public float End=>lengths[^1];
    }
    [Serializable] public class Kitten {
        public Transform root,middle,mask,eyes,tail,tip;
        public Transform[] feet;
        public V[] lane;
        [NonSerialized] public float[] lengths;
        [NonSerialized] public float gait;
    }
    public CinderVillageTime town;
    // Cast order matches CastNeighbours. A pair shares a cue only after both
    // partners have arrived. Keep the baked order stable when extending the cast.
    public Neighbour[] folk;
    public Kitten cat;
    public Transform crust,apple,fish,line,hook,cake;
    public Transform[] locals;
    public V appleSpot;
    float[] beats;
    float seconds;
    V focus;
    int period;
    static float[] Distances(V[] route){
        var ds=new float[route.Length];
        for(int i=1;i<ds.Length;i++)ds[i]=ds[i-1]+V.Distance(route[i],route[i-1]);
        return ds;
    }
    static V At(V[] lane,float[] ds,float d){
        if(d<=0)return lane[0];
        if(d>=ds[^1])return lane[^1];
        int lo=0,hi=ds.Length-1;
        while(hi-lo>1){int m=(hi+lo)/2;if(ds[m]<d)lo=m;else hi=m;}
        return V.Lerp(lane[lo],lane[hi],InverseLerp(ds[lo],ds[hi],d));
    }
    static float S(float t,float a,float b)=>SmoothStep(0,1,InverseLerp(a,b,t));
    static float Pulse(float t,float a,float b,float c,float d)=>S(t,a,b)*(1-S(t,c,d));
    static float Facing(V d)=>Atan2(d.x,d.z)*Rad2Deg;
    static Quaternion Turn(float yaw)=>Quaternion.Euler(0,yaw,0);
    static readonly V Y=V.up;
    static void Show(Transform item,bool active){
        if(item&&item.gameObject.activeSelf!=active)item.gameObject.SetActive(active);
    }
    static bool OnDuty(Neighbour a,int part)=>part>=a.opening&&part<a.closing;
    static int Partner(int i)=>i switch{0=>1,1=>0,3=>4,4=>3,5=>6,6=>5,9=>10,10=>9,15=>16,16=>15,_=>i};
    void Start(){FormRoster();Arrange((int)town.CurrentPeriod,0);}
    void LateUpdate(){
        if(!town.preview&&Time.deltaTime>0)Advance((int)town.CurrentPeriod,Time.deltaTime,Time.timeSinceLevelLoad);
    }
    // The village preview and a cold start use the same poses.
    public void Arrange(int part,float time){
        storyTime=0;ResetDay(part);beats=new float[folk.Length];cat.lengths=Distances(cat.lane);
        for(int i=0;i<folk.Length;i++){
            var a=folk[i];
            a.alarm=-5;a.lie=a.poseTime=a.brace=0;
            if(i==12||i==13)Show(quilts[i-12],false);
            a.track=a.lane;a.lengths=a.main=Distances(a.lane);a.stairs=Distances(a.home);
            a.travel=OnDuty(a,part)?0:a.stairs[^1];
            a.distance=a.phase=a.pace=a.gaze=a.delay=0;
            a.greeting=0;a.cooldown=0;a.offset=V.zero;a.working=OnDuty(a,part);beats[i]=time;
        }
        period=part;
        Advance(part,0,time);
    }
    public void Advance(int part,float dt,float now){
        if(period!=part){
            ResetFreeHour();
            if(part==0){dayIndex++;NextMorning();}
            foreach(var actor in folk)actor.poseTime=0;
            if(part==1&&period==0){
                for(int i=0;i<=1;i++)beats[i]=Repeat(beats[i],23);
                beats[5]=beats[6]=NewLap(beats[5]);
            }
            if(part==2&&period==1){
                // Start the toast together after the meeting on the inn path.
                beats[3]=beats[4]=7*Clamp01(folk[3].distance/Max(.01f,folk[3].End));
            }
            // Leave through a shared doorway in single file. First out is last back.
            for(int i=0;i<folk.Length;i++){
                var a=folk[i];
                if(OnDuty(a,period)==OnDuty(a,part))continue;
                a.delay=i switch{
                    2=>part==0?4.85f:.75f,3=>part==1?.38f:2.6f,4=>part==1?3.4f:.31f,
                    1=>5.1f,5=>part==0?3.2f:1.85f,6=>part==0?0:1.85f,7=>1.4f,9=>part==3?9.86f:3.34f,10=>5.6f,11=>2.4f,12=>part==3?15:3.1f,13=>.3f,
                    15=>6.8f,16=>1.2f,_=>.55f*(i%4)
                };
            }
        }
        period=part;seconds=now;focus=audience?audience.transform.position:town.player.position;
        if(recheck>0&&(recheck-=dt)<=0)Exchange(true);
        StoryClock(part,dt,now);
        for(int i=0;i<folk.Length;i++){
            var a=folk[i];
            if(Away(i))continue;
            bool atWork=OnDuty(a,part);
            if(!atWork||a.travel>0||!a.working){
                Commute(a,i,dt,atWork||leisure!=null&&leisure[i].outingRequested);
                beats[i]=0;
            }
        }
        for(int i=0;i<folk.Length;i++){
            var a=folk[i];
            if(!a.working)continue;
            if(!folk[Partner(i)].working){
                Move(a,0,a.yaw,dt); Show(a.tool,false);
                if(i==16)Show(bag,false);
                Pose(a,i,dt,new PoseKey{turn=Sin(now)*19});
                continue;
            }
            SelectLane(i,a);
            if(Partner(i)<i)beats[i]=beats[Partner(i)];else beats[i]+=dt*BeatRate(i);
            Act(a,i,beats[i],dt);
        }
        Show(hook,folk[12].working);Show(line,folk[12].working);
        Bread();Freight();Mouser(dt);Griddle();VillageLife(dt);StreetStories();
        if(leisure!=null&&dt>0)FreeTime(dt);
    }
    void Commute(Neighbour a,int i,float dt,bool toWork){
        a.working=false;
        a.delay=Max(0,a.delay-dt);
        if(AtBed(a,i,dt,toWork))return;
        a.brace=MoveTowards(a.brace,0,dt*.66f);
        bool late=i==2&&toWork&&period==0;
        bool homeward=(i==5||i==6)&&!toWork&&period==2;
        float step=a.delay>0?0:a.speed*dt;
        if(late)step*=1.87f;
        if(homeward&&a.travel<13){
            // Wait at the court exit for the other runner before setting off.
            if(a.travel<=0&&a.distance<=.001f&&folk[11-i].distance>.001f)step=0;
            step*=i==5?.89f:1.06f;
        }
        if(i==12&&period==3&&a.delay>0&&a.travel<=.001f){
            Stargaze(a,dt);return;
        }
        if(a.distance>.001f){
            float previous=a.distance;
            // Both runners keep the same direction until their own exit.
            if(i==5||i==6){
                a.distance=MoveTowards(a.distance,a.End,step);
                if(a.distance==a.End)a.distance=0;
            }else a.distance=MoveTowards(a.distance,0,step);
            var target=At(a.track,a.lengths,a.distance)+V.forward*a.brace;
            if(step>0&&GuestTraffic(a.root.position,target)<1){
                a.distance=previous;target=a.root.position;
            }
            Walk(a,target,a.yaw,dt);
        }else{
            var prevTravel=a.travel;
            var prevOffset=a.offset;
            a.travel=MoveTowards(a.travel,toWork?0:a.stairs[^1],step);
            V point=At(a.home,a.stairs,a.travel);
            if(dt>0&&a.travel>0&&a.travel<a.stairs[^1]){
                V along=At(a.home,a.stairs,a.travel+.33f)-At(a.home,a.stairs,a.travel-.33f);
                point=PassBy(a,point,toWork?-along:along,dt);
            }else a.offset=V.zero;
            int give=step>0?GuestTraffic(a.root.position,point+V.forward*a.brace):1;
            if(give<0){
                a.travel=MoveTowards(prevTravel,toWork?a.stairs[^1]:0,step);
                a.offset=prevOffset;
                point=At(a.home,a.stairs,a.travel);
                var along=At(a.home,a.stairs,a.travel+.33f)-At(a.home,a.stairs,a.travel-.33f);
                point=PassBy(a,point,toWork?along:-along,dt);
                if(GuestTraffic(a.root.position,point+V.forward*a.brace)<1)give=0;
            }
            if(give==0){
                a.travel=prevTravel;a.offset=prevOffset;point=a.root.position-V.forward*a.brace;
            }
            float direction=toWork?a.yaw:a.indoors;
            if(storyReady&&(i==3||i==4)){
                direction=Facing(folk[7-i].home[^1]-a.home[^1])+(i==3?26:-22);
            }
            Walk(a,point+V.forward*a.brace,direction,dt);
            a.working=toWork&&a.travel<=0;
        }
        bool inside=!toWork&&a.travel>=a.stairs[^1]-.001f;
        float t=seconds+i*1.337f;
        var key=new PoseKey();
        if(inside){
            float nap=period==3?Pulse(Repeat(t,15),3,5,10,10.7f):0;
            key.nod=5+nap*26; key.sleep=nap;
            key.turn=21*Sin(t*.68f)*(1-nap);
            key.lean=4*Sin(t*.87f);
            key.left=-27;key.right=-9;
            key.attention=1-nap;
            if(i==5||i==6){
                float yawn=Pulse(Repeat(t,12.3f),2,2.72f,4.1f,4.7f);
                key.right=-25-92*yawn;key.lean=7*yawn;key.sleep=Max(key.sleep,yawn);
            }
            if(i==3||i==4)InnAtHome(i,t,ref key);
        }
        if(!inside)key.attention=.74f;
        // Carry the wrapped supper all the way home, including the stairs.
        float supper=i==16&&!toWork&&period==2?S(a.stairs[^1]-a.travel,0,.69f):0;
        if(supper>0){key.left=key.right=-58*supper;key.lOut=key.rOut=-12;key.reach=.052f;}
        Indoors(a,i,inside,ref key);
        if(late)Hurry(a,ref key);
        if(homeward&&a.travel>2.1f&&a.travel<12){
            var other=folk[11-i];
            float chat=Pulse(a.travel,2.1f,3,10.6f,12)*Pulse((a.root.position-other.root.position).sqrMagnitude,0,.26f,3,6);
            key.turn=(i==5?-46:46)*chat;
            key.nod=chat*Sin(t*6)*9;
            key.left=-12-53*chat*Pulse(Repeat(t,3.4f),0,.44f,1.08f,1.5f);
        }
        if(i==2&&inside&&period==3)Polish(ref key);
        Pose(a,i,dt,key);
        if(i==16)Parcel(a,supper);
        HouseProps(a,i,inside);
        Show(a.tool,false);
    }
    // Move off the centre line only on level, clear ground. Retain the
    // same side for the whole pass rather than swapping sides each frame.
    V PassBy(Neighbour a,V p,V direction,float dt,bool outing=false){
        direction.y=0;direction.Normalize();
        V tangent=V.Cross(Y,direction);
        float width=0,side=0;
        void Consider(V other,float space){
            V d=other-p;if(d.sqrMagnitude>1.8f||Abs(d.y)>.52f)return;
            float along=V.Dot(direction,d);
            float lateral=V.Dot(tangent,d);
            float need=(space-Abs(lateral))*(1-S(Abs(along),.48f,1.17f));
            if(need>width){width=need;side=lateral>0?-1:1;}
        }
        Consider(town.player.position,.74f);
        if(!outing){
            foreach(var other in locals)Consider(other.position,.655f);
            foreach(var b in folk)if(b!=a)Consider(b.root.position,.62f);
        }
        if(width<=0&&a.offset==V.zero)return p;
        if(a.offset.sqrMagnitude>.018f&&width>0)side=V.Dot(a.offset,tangent)<0?-1:1;
        float room=outing?Min(a.distance,a.End-a.distance):Min(a.travel,a.stairs[^1]-a.travel);
        V target=tangent*(side*Min(width,room*.8f));
        V want=V.MoveTowards(a.offset,target,dt*1.91f);
        V probe=p+want;
        if(Physics.Raycast(probe+Y*.24f,-Y,out var hit,.48f,Physics.DefaultRaycastLayers,QueryTriggerInteraction.Ignore)
           &&hit.normal.y>.77f&&Abs(hit.point.y-p.y)<.14f
           &&!Physics.CheckCapsule(probe+Y*.39f,probe+Y*.81f,.237f,Physics.DefaultRaycastLayers,QueryTriggerInteraction.Ignore)){
            a.offset=want;
            probe.y=MoveTowards(p.y,hit.point.y+.011f,Min(.081f,want.magnitude*.39f));
            return probe;
        }
        a.offset=V.MoveTowards(a.offset,V.zero,dt*2.1f);
        return p+a.offset;
    }
    void Move(Neighbour a,float fraction,float yaw,float dt){
        float old=a.distance;
        var oldOffset=a.offset;
        a.distance=a.End*Clamp01(fraction);
        V p=At(a.track,a.lengths,a.distance);
        if(dt>0&&a.End>1&&a.distance>0&&a.distance<a.End&&
           (a.offset!=V.zero||((approach>.25f||a.alarm>0)&&(town.player.position-p).sqrMagnitude<3))){
            V along=At(a.track,a.lengths,a.distance+.33f)-At(a.track,a.lengths,a.distance-.33f);
            p=PassBy(a,p,a.distance<old?-along:along,dt,true);
        }else a.offset=V.zero;
        p+=V.forward*a.brace;
        // Work beats already cap catch-up speed. Pause the step if a customer
        // is crossing the vendor's lane and resume on the next clear beat.
        if(dt>0&&a.End>0&&GuestTraffic(a.root.position,p)<1){
            a.distance=old;a.offset=oldOffset;p=a.root.position;
        }
        Walk(a,p,yaw,dt);
    }
    static void Walk(Neighbour a,V pos,float yaw,float dt){
        V delta=pos-a.root.position;delta.y=0;
        float length=delta.magnitude;
        if(dt>0){
            if(length>.0001f)yaw=Facing(delta);
            a.phase+=length*12.4f/a.root.localScale.x;
            a.pace=MoveTowards(a.pace,Clamp01(length/dt*1.4f),dt*7);
            yaw=MoveTowardsAngle(a.root.eulerAngles.y,yaw,dt*385);
        }
        a.root.SetPositionAndRotation(pos,Turn(yaw));
    }
    struct PoseKey {
        public float reach, left,right,lOut,rOut,turn,nod,bow,lean,sleep,squat,twist,attention;
    }
    void Pose(Neighbour a,int i,float dt,PoseKey k){
        // Path progress and paired cues stay continuous. Only skeletal poses
        // are sampled less often in the background.
        if(dt>0){
            float sqr=(a.root.position-focus).sqrMagnitude;
            a.poseTime+=dt;
            if(sqr>324&&a.poseTime<(sqr>1296?.080f:.032f))return;
            dt=a.poseTime;
        }
        a.poseTime=0;
        if(a.lie<=.01f)Surprise(a,ref k,dt);
        int person=ResidentAt(i);
        float t=seconds+person*4.37f;
        float style=.86f+.048f*(person%7);
        float stride=Sin(a.phase)*a.pace;
        bool hauling=(i==3||i==4)&&period==1&&a.working;
        float swingAmount=hauling?1:23;
        k.lean+=.92f*stride*((i%3)-1);
        k.bow+=a.pace*(i==6?9:i==13?-3:0);
        float idle=Sin(t*(2.7f+.052f*i));
        float glance=0;
        // A single nod or raised hand on approach, never a repeating wave
        // while the player is standing in front of the same neighbour.
        a.cooldown=Max(0,a.cooldown-dt);
        a.greeting=Max(0,a.greeting-dt);
        if(k.attention>0){
            V to=a.root.InverseTransformPoint(town.player.position);
            if(to.sqrMagnitude<6.8f&&to.z>0){
                glance=Clamp(Facing(to),-53,53)*k.attention;
                if(a.cooldown==0&&k.attention>.68f&&Abs(glance)<45&&to.sqrMagnitude>1.25f)
                    a.greeting=1.3f;
                a.cooldown=6.5f;
            }
        }
        if(a.greeting>0&&k.attention>0){
            float hi=Pulse(a.greeting,0,.3f,.96f,1.3f)*k.attention;
            if(k.left>-35&&i!=4){
                k.left-=109*hi;k.lOut+=(17+12*Sin(a.greeting*12))*hi;
            }else k.nod+=11*hi;
        }
        a.gaze=MoveTowards(a.gaze,glance,dt*127);
        float blink=Max(k.sleep,1-Abs(Repeat(t,3.42f+.042f*person)-.12f)/.108f);
        a.eyes.localScale=new V(1,1-.964f*blink,1);
        a.body.localPosition=new V(.013f*stride,.224f+.006f*idle+.025f*Abs(stride)-k.squat,.03f*k.squat);
        a.body.localRotation=Quaternion.Euler(k.bow+2.8f*a.pace,5*stride+k.twist,k.lean-2*stride);
        a.head.localRotation=Quaternion.Euler(k.nod+1.8f*idle-Abs(a.gaze)*.17f,k.turn+a.gaze,Sin(t*1.6f)*2.4f);
        a.left.localPosition=new V(-.182f,.105f,.014f+k.reach);
        a.right.localPosition=new V(.182f,.105f,.014f+k.reach);
        a.left.localRotation=Quaternion.Euler(k.left-6-swingAmount*style*stride+idle,0,-11-k.lOut);
        a.right.localRotation=Quaternion.Euler(k.right-6+swingAmount*style*stride-idle,0,11+k.rOut);
        for(int leg=0;leg<2;leg++){
            if(i==5||i==6||i==11)a.legs[leg].localPosition=new V((leg==0?-1:1)*.092f,.224f,0);
            float swing=leg==0?-stride:stride;
            float lift=Max(0,Cos(a.phase)*(leg==0?-1:1))*a.pace;
            a.legs[leg].localRotation=hauling?Quaternion.Euler(-8*lift,0,(i==3?-1:1)*32*swing):Quaternion.Euler(-34*swing-14*lift,0,0);
            var foot=a.legs[leg].localPosition+new V(0,-.163f+lift*.065f,swing*.107f);
            if(hauling){foot.z=0;foot.x+=(i==3?-1:1)*.084f*swing;}
            a.boots[leg].position=a.root.TransformPoint(foot);
            a.boots[leg].localRotation=Quaternion.Euler(34*swing+23*lift,0,0);
        }
    }
    static void Hold(Neighbour a,Transform prop,Quaternion rot){
        prop.SetPositionAndRotation(a.Palm(),a.root.rotation*rot);
    }

    void Act(Neighbour a,int i,float time,float dt){
        PoseKey k=new PoseKey();
        float t=time,f=0,yaw=a.yaw;
        Quaternion held=Quaternion.identity;
        bool carry=true;
        switch(i){
            case 0: case 1:{ // Barley and Jam share one loaf.
                t=Repeat(time,period==0?23:31);
                bool baker=i==0;
                f=baker?Pulse(t,1,3.8f,14,16.8f):0;
                if(baker)yaw=LerpAngle(83,a.yaw,f);
                float wave=Pulse(t,2.3f,2.8f,3.5f,4.1f);
                float pass=Pulse(t,4.6f,5.3f,6,6.72f);
                float bite=Pulse(t-(baker?.76f:0),7.3f,7.88f,8.41f,9.1f)+Pulse(t,10,10.48f,10.98f,11.68f);
                k.reach=.047f;
                k.left=baker?-45-38*pass:-12-wave*126;
                k.lOut=wave*(19+13*Sin(14*t))-pass*24;
                k.right=baker?-52-53*bite:-10-69*pass-94*bite-42*Pulse(t,12,12.5f,13,13.55f);
                k.rOut=baker?-16*pass:0;
                k.nod=pass*13-bite*8+5*Sin(t*6)*Pulse(t,12,12.3f,13.2f,13.8f);
                k.bow=8*pass;k.turn=7*Sin(2*t);k.attention=t>14?1:0;
                if(period==0){
                    float hot=Pulse(t,6.79f,7.38f,7.64f,8.02f);
                    float thanks=Pulse(t,12.32f,12.89f,13.4f,14.23f);
                    k.nod+=hot*9+thanks*(baker?-9:12);
                    k.bow+=thanks*(baker?5:21);k.sleep=thanks;
                    k.left-=hot*68+thanks*(baker?56:9);
                    k.lOut+=hot*(22+11*Sin(t*14));
                }
                carry=t<12.05f||t>17;
                break;
            }
            case 2: case 13:{ // Ember copies the smith. Spoke repairs a wheel.
                bool pupil=i==2;
                if(!pupil&&period==1){
                    carry=false;Hone(time,ref k);break;
                }
                t=pupil?seconds-.38f:time*.73f+1.8f;
                float hit=CinderRoutine.StrokeTime(t);
                float watch=Pulse(Repeat(t,3.94f),2.02f,2.43f,3.28f,3.84f);
                float lift=Pulse(hit,.03f,.396f,.41f,CinderRoutine.Impact);
                lift+=.16f*Pulse(hit,.58f,.665f,.697f,.93f);
                if(!pupil)lift*=.78f;
                k.turn=(pupil?-54:32)*watch;k.nod=17-11*watch+6*lift;
                k.right=-50-54*lift;k.rOut=-5+36*lift;k.left=-38+23*lift;
                k.bow=6-13*lift;k.reach=pupil?.021f:.064f;
                held=Quaternion.AngleAxis(-34*lift,V.forward)*Quaternion.Euler(-6-84*lift,0,0);
                break;
            }
            case 3: case 4:{ // Malt and Hops, outside the inn.
                bool tipsy=i==4;
                bool supper=period>=2;
                t=Repeat(time,supper?30:40);
                f=Pulse(t,1,7,18,25);
                if(!supper){
                    carry=false;
                    if(t<7.94f||t>16.7f)Porters(t,ref k);
                    else PennyGame(tipsy,t,ref k);
                    break;
                }
                float toast=Pulse(t,8,8.55f,9.31f,10.02f);
                float sip=Pulse(t-(tipsy?.22f:0),10.2f,11,12.2f,13);
                float escort=Pulse(t,16.7f,18,25,26);
                float wobble=tipsy?Sin(time*4.7f):0;
                k.reach=.042f+.078f*toast;
                k.twist=(tipsy?1:-1)*15*toast;
                k.bow=11*toast;
                k.right=-41-54*toast-69*sip;
                k.rOut=-18*toast;
                k.left=-15-64*escort-62*Pulse(t,14,14.5f,15.3f,16);
                k.lOut=escort*65;
                if(tipsy){
                    (k.left,k.right)=(k.right,k.left);
                    (k.rOut,k.lOut)=(k.lOut,k.rOut);
                }
                k.nod=-18*sip-9*toast+6*Sin(t*5.8f)*Pulse(t,13,14,15.6f,17);
                k.lean=wobble*(4+escort*9)+(tipsy?-5:4)*escort;
                k.turn=Sin(t*1.7f)*8+(tipsy?22:-22)*escort;
                // Old friends sometimes disagree before making up.
                if(Variant(3,FloorToInt(time/30))<.59f){
                    float huff=Pulse(t,13.05f,13.78f,14.89f,15.45f);
                    float sorry=Pulse(t,15.24f,15.69f,16.17f,16.75f);
                    k.turn+=(tipsy?-58:58)*huff;
                    k.twist+=huff*(tipsy?-22:22);k.nod+=sorry*21;
                    k.bow+=sorry*19-huff*10;
                    k.sleep=Max(huff,sorry);
                    if(tipsy){k.rOut+=56*sorry+51*huff;k.right-=94*sorry+76*huff;}
                    else{k.lOut+=56*sorry+51*huff;k.left-=94*sorry+76*huff;}
                    k.lean+=(tipsy?-8:8)*huff;
                }
                a.brace=((tipsy?1:-1)*.225f+.037f*Sin(4.1f*t))*escort;
                yaw=LerpAngle(a.yaw,-90,escort);
                if(escort>0){
                    carry=escort<.2f;
                    Support(tipsy,escort,ref k);
                    if(tipsy)k.lean+=escort*6.4f*Sin(4.1f*t);
                }
                k.attention=t<1||t>26?.7f:0;
                held=Quaternion.Euler(-32*sip,0,8*wobble);
                break;
            }
            case 5: case 6:{ // Acorn and Hazel run around the east court.
                float cycle=RunTime(period)+3.1f;
                float phase=Repeat(time,RoundTime(period));
                if(phase<BreakTime(period)){
                    PlayBreak(a,i,phase,ref k,ref yaw);break;
                }
                t=phase-BreakTime(period);
                float chase=Clamp01(t/(cycle-3.1f));
                f=Repeat(chase+.017f*Sin(chase*PI*4),1);
                float pause=S(t,cycle-3.1f,cycle-2.7f);
                float wave=Pulse(t,cycle-2.65f,cycle-2.1f,cycle-1.23f,cycle-.6f);
                float ahead=Repeat(f+.016f,1);
                V dir=At(a.track,a.lengths,ahead*a.End)-At(a.track,a.lengths,f*a.End);
                yaw=LerpAngle(Facing(dir),i==5?194:14,pause);
                k.left=-22-94*wave;k.lOut=wave*(22+14*Sin(14*t));k.right=-17;
                k.turn=i==5?34*Sin(t*1.4f):0;k.bow=7*(1-pause);
                k.lean=5*Sin(time*3);k.attention=pause;
                if(Variant(6,FloorToInt(time/cycle))<.61f){
                    float sit=Pulse(t,cycle-3.08f,cycle-2.46f,cycle-.86f,cycle-.16f);
                    k.squat=.103f*sit;k.bow-=sit*6;k.nod-=8*sit;
                    k.left=Lerp(k.left,-20,sit);
                }
                break;
            }
            case 7:{ // Heather, street sweeping.
                t=Repeat(time,19);
                f=Pulse(t,5,8,13,16);
                if(period==2){
                    carry=false;
                    float inspect=Pulse(t,8.52f,9.3f,11.52f,12.6f);
                    k.turn=21*Sin(t*1.29f);k.nod=-16*inspect;
                    k.right=-38-62*inspect;k.left=-22-59*inspect;
                    k.reach=.055f;k.rOut=24;k.attention=1-inspect;
                    break;
                }
                float rest=Pulse(t,16,17,17.8f,19);
                float arc=Sin(time*4.5f)*(1-rest);
                k.reach=.059f;k.left=-22-92*rest;k.right=-45;k.rOut=33+arc*12;k.twist=arc*15;
                k.bow=10*(1-rest);k.nod=18-19*rest;k.turn=12*arc;k.attention=rest;
                held=Quaternion.Euler(-26+12*rest,0,-14+arc*11);
                break;
            }
            case 8:{ // Linen, washing and wringing.
                t=Repeat(time,14.6f);
                float lift=Pulse(t,4,5.42f,7.8f,9);
                float wring=Pulse(t,5.56f,5.94f,7.4f,7.85f)*Sin(t*12);
                k.reach=.108f-.04f*lift;k.left=-37-57*lift-9*wring;k.right=-37-57*lift+9*wring;
                k.rOut=k.lOut=-15;k.bow=19-19*lift+5*Sin(5*t);k.nod=15-16*lift;
                k.attention=t>10?.65f:0;
                if(period==1){
                    float inspect=Pulse(t,8.8f,10.32f,12.93f,14.4f);
                    float snap=Pulse(t,9.76f,10.73f,11.8f,12.33f)*Sin(11*t);
                    k.left=k.right=Lerp(k.left,-85+16*snap,inspect);
                    k.nod-=17*inspect;k.bow*=1-inspect;k.turn=14*inspect*Sin(2.1f*t);
                    k.reach+=.03f*inspect;
                }
                break;
            }
            case 9: case 10:{ // A tied parcel slips off the top of the crate.
                t=FreightTime(time);
                int visit=FloorToInt((time+2.2f*Sin(.127f*time))/38);
                bool returning=Variant(9,visit)>.39f;
                if(i==9){
                    if(t<4.65f)Helping=false;
                    else if(t<5.54f)Helping=(folk[10].root.position-appleSpot).sqrMagnitude<.84f;
                }
                float drop=Pulse(t,5.64f,6.28f,7.77f,8.55f);
                float stoop=Pulse(t,6.88f,7.68f,8.2f,9.16f);
                float pass=Pulse(t,9.18f,9.8f,10.67f,11.34f);
                if(i==9){
                    f=Pulse(t,.4f,5.2f,14.1f,19);
                    k.reach=.081f;k.left=k.right=-62;k.rOut=k.lOut=-12;
                    k.turn=drop*23;k.bow=11*drop;k.nod=23*drop;k.lean=-11*drop;
                    if(!Helping){
                        k.squat=.105f*stoop;k.bow+=29*stoop;k.left+=23*stoop;
                        k.right+=12*stoop;k.lean+=stoop*13;
                        k.left-=19*pass;k.nod+=19*pass;
                    }else k.nod+=9*Pulse(t,10.6f,11,11.4f,11.8f);
                }else{
                    f=returning?Pulse(t,.22f,2.14f,2.27f,4.58f)+Pulse(t,14.26f,18,29,36.5f)
                                :Pulse(t,.33f,4.45f,10.6f,15.36f)+Pulse(t,22,27,31,36);
                    if(!Helping){ k.turn=9*Sin(time);k.attention=1;break; }
                    k.right=-11-29*stoop-76*pass;
                    k.left=-17-83*drop+51*stoop;
                    k.reach=.058f*pass;k.bow=49*stoop;k.squat=.13f*stoop;k.nod=14*drop-18*stoop;
                    k.turn=Sin(t*3)*9;k.attention=1-drop-pass;
                }
                break;
            }
            case 11:{ // Brine and Nutmeg, by the market bench.
                t=FishTime(time);
                if(period==2){
                    // At closing time Brine offers the last sprat willingly.
                    float low=Pulse(t,2.9f,4.31f,8.16f,9.63f);
                    float pet=Pulse(t,5.51f,6.36f,7.74f,8.65f);
                    f=Pulse(t,12,17.54f,22.5f,28);
                    k.turn=9*Sin(t);k.bow=7+12*low;k.nod=10+7*low;
                    k.right=-45+10*low;k.left=-21-24*low-19*pet*Sin(6*t);
                    k.reach=.075f;k.squat=.058f*low;k.attention=1-low;
                    break;
                }
                if(!FishChase(time)){Tease(t,ref k);break;}
                f=Pulse(t,6.32f,9.76f,15,20.5f);
                float chase=Pulse(t,5.2f,6,10,11);
                float coax=Pulse(t,10,10.9f,12.89f,13.68f);
                k.left=-26-102*chase;k.lOut=chase*(25+9*Sin(14*t));
                k.reach=.051f;k.right=-51-31*chase;k.nod=22;k.bow=6+19*coax;
                k.squat=.09f*coax;k.turn=Sin(t*2.1f)*8;k.attention=t>21?1:0;
                break;
            }
            case 12:{ // Lodestone, magnet fishing.
                t=Repeat(time+7,24);
                float tug=Pulse(t,9.5f,9.92f,12.84f,14.7f);
                float doze=Pulse(t,1,3,8.7f,9.31f);
                k.right=-61-27*tug;k.rOut=-9;k.left=-31-35*tug;
                k.nod=11+17*doze-12*tug;k.sleep=doze;
                float lean=Pulse(t,15.5f,16.72f,20.9f,22.32f);
                k.bow=4+8*doze-15*tug+19*lean;k.lean=3*Sin(t);
                k.left-=53*lean;k.reach=.056f*lean;k.nod+=9*lean;
                held=Quaternion.Euler(-30-25*tug+3*Sin(t*2),0,0);
                break;
            }
            case 14:{ // Wick, the night watch.
                t=Repeat(time,28);
                f=Pulse(t,2,10,18.5f,26.5f);
                k.turn=Sin(time*1.65f)*27;k.right=-42;
                k.rOut=13;k.attention=.8f;held=Quaternion.Euler(Sin(time*9)*a.pace*11,0,0);
                Watch(t,ref k);
                break;
            }
            case 15: case 16:{ // Saffron tosses a griddle cake for Biscuit.
                t=Repeat(time,23);
                float flip=Pulse(t,5.2f,5.54f,5.71f,6.21f);
                float offer=Pulse(t,7.3f,7.95f,8.75f,9.3f);
                bool wrap=Wrap(time);
                float eat=wrap?0:Pulse(t,10.23f,11.11f,12.32f,13);
                float pay=Pulse(t,5.86f,6.28f,7.36f,7.79f);
                if(i==15){
                    k.reach=.047f;
                    k.left=-22-63*pay-81*Pulse(t,2,2.5f,3.04f,3.75f);
                    k.right=-59-27*flip-22*offer;k.rOut=-6;
                    k.nod=15-31*Pulse(t,5.3f,5.87f,6.1f,6.61f);
                    k.turn=14*Sin(t*.8f);k.bow=4;
                    held=Quaternion.Euler(-21*flip+12*offer,0,0);
                }else{
                    f=Pulse(t,.4f,4.9f,14.3f,19.1f);
                    k.right=-56-13*offer-37*eat;k.rOut=-12;k.reach=.048f;
                    k.left=-16-59*pay-79*Pulse(t,12.9f,13.2f,13.73f,14.1f);
                    float wrapped=wrap?Pulse(t,9.21f,10,19.3f,20.05f):0;
                    k.left=Lerp(k.left,-58,wrapped);k.lOut=-12*wrapped;
                    carry=wrapped<.5f;
                    float choose=Pulse(t,2.18f,3.1f,4.38f,4.9f);
                    k.nod=-24*flip+6*Sin(t*6)*eat;k.turn=6*Sin(t)+32*choose*Sin(4*t);
                    k.sleep=eat*.94f;k.attention=1-f;
                }
                if(period==1)Bargain(i==15,t,ref k);
                break;
            }
        }
        if(dt>0&&a.End>0){
            // Limit catch-up after a shift change, including the wrap point of the chase.
            float step=(i==5||i==6||i==11?2.95f:1.72f)*dt;
            float target=f*a.End;
            if(i==5||i==6){
                if(target-a.distance>a.End*.5f)target-=a.End;
                if(target-a.distance<-a.End*.5f)target+=a.End;
                f=Repeat(MoveTowards(a.distance,target,step)/a.End,1);
            }else f=MoveTowards(a.distance,target,step)/a.End;
        }
        if((i==3||i==4)&&period==1){
            a.brace=MoveTowards(a.brace,0,dt*.66f);
            float oldYaw=a.root.eulerAngles.y;
            Move(a,f,yaw,dt);
            a.root.rotation=Turn(dt==0?yaw:MoveTowardsAngle(oldYaw,yaw,dt*370));
        }else{
            Move(a,f,yaw,dt);
            if((i==3||i==4)&&period==2&&a.brace!=0)a.root.rotation=Turn(yaw);
        }
        Pose(a,i,dt,k);
        Show(a.tool,carry);
        if(i==5||i==6)PlayHop(a,i,time);
        if((i==5||i==6||i==11)&&k.squat>0){
            for(int j=0;j<2;j++){
                a.legs[j].localPosition=new V((j==0?-1:1)*.092f,.224f-k.squat,0);
                a.legs[j].localRotation=Quaternion.Euler(-801*k.squat,0,0);
                if(i==11||Repeat(time,RoundTime(period))<BreakTime(period)){
                    // Keep both boot soles planted during a short catch or crouch.
                    var leg=a.legs[j];
                    leg.localRotation=Quaternion.Euler(-296*k.squat,0,0);
                    a.boots[j].position=a.root.TransformPoint(leg.localPosition+Y*(k.squat-.163f));
                    a.boots[j].localRotation=Quaternion.Inverse(leg.localRotation);
                }else a.boots[j].localPosition=new V(0,-.163f,0);
            }
        }
        if(!a.tool||!carry&&i!=16)return;
        Hold(a,a.tool,held);
        if(i==7){
            // Keep the ferrule near the paving and the shaft outside the hood.
            var grip=a.Palm();
            var up=a.tool.up;
            float down=(grip.y-a.root.position.y-.04f)/Max(.55f,up.y);
            a.tool.position=grip+up*(.41f-down);
        }
        if(i==16){
            a.tool.position+=a.root.forward*.13f;
            Parcel(a,Wrap(time)?Pulse(t,9.21f,10,19.3f,20.05f):0);
        }
        if(i==0)a.tool.position+=a.root.forward*.062f;
        if(i==3||i==4){
            float reach=Pulse(t,8,8.55f,9.31f,10.02f);
            a.tool.position=a.Palm(i==3)+a.root.forward*(.072f+.048f*reach)+Y*(.029f+.036f*reach);
            InFront(a,a.tool,.249f);
        }
        if(i==8||i==9){
            V p=(a.Palm()+a.Palm(false))*.5f;
            if(i==9&&!Helping){
                float freeHand=Pulse(t,6.2f,7.03f,10.33f,11.1f);
                p=V.Lerp(p,a.Palm()+Y*.057f,freeHand*.81f);
            }
            a.tool.position=p+a.root.forward*(i==9?.127f:.147f);
            a.tool.rotation=a.root.rotation*Quaternion.Euler(0,0,i==9?k.lean:7*Sin(12*t));
            if(i==9)InFront(a,a.tool,.327f+.038f*S(k.bow,7,30));
        }
        if(i==12){
            a.tool.position+=a.root.forward*.048f;
            V top=a.tool.TransformPoint(0,0,1.56f);
            float reel=Pulse(t,9.6f,10.54f,12.76f,14);
            V end=new V(top.x,Lerp(-.28f,top.y-.42f,reel),top.z);
            end+=a.root.right*(.048f*Sin(5*t));
            line.position=top;line.up=top-end;
            line.localScale=new V(1,V.Distance(end,top),1);
            hook.position=end;
        }
    }

    void Bread(){
        var a=folk[0];var b=folk[1];
        float t=Repeat(beats[0],period==0?23:31);
        bool on=a.working&&b.working;
        Show(crust,on&&(t<11.86f||t>17));
        if(!on)return;
        float pass=S(t,5.2f,5.98f);
        a.tool.localScale=V.one*(1-.31f*S(t,8.1f,8.8f)-.69f*S(t,10.5f,12.05f)+S(t,17,17.36f));
        crust.localScale=V.one*(1-.31f*S(t,7.4f,8.1f)-.69f*S(t,10.5f,11.86f)+S(t,17,17.36f));
        V from=V.Lerp(a.Palm()-a.root.right*.123f+a.root.forward*.063f,a.Palm(false)+a.root.forward*.068f,S(t,4.12f,4.89f));
        V to=b.Palm()+b.root.forward*.085f;
        crust.position=V.Lerp(from,to,pass)+Y*(.019f+.068f*Sin(PI*pass));
        if(pass>.95f)InFront(b,crust,.276f);
        crust.rotation=Quaternion.Slerp(a.root.rotation,b.root.rotation,pass);
    }
    // Leave quiet stretches between mishaps, with different intervals per pair.
    static float FreightTime(float t)=>Repeat(t+2.2f*Sin(.127f*t),38);
    static float FishTime(float t)=>Repeat(t+2.6f*Sin(.096f*t),42);
    void Freight(){
        var a=folk[9];var b=folk[10];
        bool on=a.working&&b.working;Show(apple,false);Show(packet,on);
        if(!on)return;
        float t=FreightTime(beats[9]);
        V box=a.tool.TransformPoint(.025f,.109f,.051f);
        V hand=Helping?b.Palm()+b.root.forward*.067f:a.Palm(false)+a.root.forward*.069f;
        float fall=S(t,5.48f,6.37f),pick=S(t,7.42f,8.07f),give=S(t,9.79f,10.56f);
        V landing=Helping?appleSpot:V.Lerp(appleSpot,a.root.position,.39f);
        landing.y=appleSpot.y;
        V p=V.Lerp(box,landing,fall)+Y*(.14f*Sin(PI*fall)+.048f*Pulse(t,6.37f,6.49f,6.51f,6.74f));
        p=V.Lerp(p,hand,pick);
        if(!packet)return;
        packet.position=V.Lerp(p,box,give)+Y*.107f*Sin(PI*give);
        packet.rotation=Quaternion.Euler(0,38,360*fall);
    }
    void Griddle(){
        var cook=folk[15];var guest=folk[16];
        float t=Repeat(beats[15],23);
        bool on=cook.working&&guest.working&&t<12.1f;
        Show(cake,on);
        if(!on)return;
        float flip=Clamp01((t-5.49f)/1.04f),give=S(t,7.82f,8.54f);
        V pan=cook.tool.TransformPoint(0,.043f,.246f);
        V dish=guest.tool.position+Y*.095f;
        cake.position=V.Lerp(pan,dish,give)+Y*(.61f*4*flip*(1-flip)+.102f*Sin(PI*give));
        cake.localScale=V.one*(1-(Wrap(beats[15])?S(t,9.21f,9.64f):S(t,11.08f,12.1f)));
        cake.rotation=Quaternion.Euler(360*flip,16,0);
    }
    void Mouser(float dt){
        var a=folk[11];
        bool on=a.working;
        float t=on?FishTime(beats[11]):0;
        float f=Pulse(t,5.44f,9.2f,15.36f,20.92f);
        float d=cat.lengths[^1]*f;
        // The kitten sniffs its way up to the counter before each theft.
        d=Max(d,1.86f*(1-Pulse(t,1.14f,4.27f,21.5f,24.17f)));
        bool dusk=on&&period==2;
        bool game=on&&!dusk&&!FishChase(beats[11]);
        float nibble=0,pounce=0;
        if(dusk){
            d=Lerp(1.86f,.14f,Pulse(t,.3f,3.92f,10,13.3f));
            // The cat stays in front on the way to the bench and back.
            d+=Pulse(t,12,17.54f,22.5f,28)*(cat.lengths[^1]-1.86f);
            d=Max(d,Min(cat.lengths[^1],a.distance));
            nibble=Pulse(t,5.1f,5.78f,8.3f,9.25f);
            pounce=Arc(Clamp01((t-3.14f)/.46f));
        }
        if(game){
            d=Lerp(1.86f,.042f,Pulse(t,.9f,3.2f,14.6f,18.7f));
            pounce=CatJump(t);
        }
        float up=period==3?1:0;
        perched=dt==0?up:MoveTowards(perched,up,dt*.61f);
        V p=At(cat.lane,cat.lengths,d)+Y*(.134f*pounce);
        float jump=S(perched,.47f,.96f);
        if(perched>0)p=V.Lerp(p,perch,jump)+Y*(.493f*Sin(PI*jump));
        V delta=p-cat.root.position;
        if(dt>0&&delta.magnitude>dt*3.35f)p=V.MoveTowards(cat.root.position,p,dt*3.35f);
        delta=p-cat.root.position;
        float run=dt>0?Clamp01(delta.magnitude/dt):0;
        float yaw=Facing(run>.1f?delta:a.root.position-p);
        if(!on&&run<.1f)yaw=-124;
        if(dt>0)yaw=MoveTowardsAngle(cat.root.eulerAngles.y,yaw,dt*560);
        cat.root.SetPositionAndRotation(p,Turn(yaw));
        cat.gait+=delta.magnitude*12;
        float bob=.006f*Sin(seconds*3)+run*.029f*Abs(Sin(cat.gait));
        float curl=S(perched,.84f,1);
        cat.middle.localScale=V.Lerp(V.one,new V(1.21f,.87f,1.03f),curl);
        cat.middle.localPosition=Y*(.243f+bob-.104f*curl);
        cat.mask.localPosition=V.Lerp(new V(0,.127f,.217f),new V(-.026f,.038f,.227f),curl);
        cat.mask.localRotation=Quaternion.Euler(Lerp(on?-9+nibble*(34+5*Sin(t*11)):14,19,curl),Lerp(6*Sin(seconds*2),-25,curl),-11*curl);
        cat.tail.localRotation=Quaternion.Euler(Lerp(12+13*Sin(seconds*2),-41,curl),Lerp(25*Sin(seconds*1.76f),-86,curl),0);
        cat.tip.localRotation=Quaternion.Slerp(Quaternion.Euler(-25+18*Cos(seconds*2),8,14),Quaternion.Euler(-21,0,96),curl);
        cat.eyes.localScale=new V(1,on?1-.95f*Pulse(Repeat(seconds,4.2f),.1f,.18f,.22f,.3f):.035f,1);
        for(int j=0;j<4;j++){
            cat.feet[j].localPosition=new V(j%2==0?-.073f:.073f,.197f-.076f*curl,j<2?.138f:-.15f);
            cat.feet[j].localRotation=Quaternion.Euler((j<2?-1:1)*56*jump+run*35*Sin(cat.gait+((j==1||j==2)?PI:0)),0,0);
        }
        Show(fish,on);
        if(!on)return;
        if(dusk){
            float serve=S(t,3.89f,4.47f);
            V hand=a.Palm()+a.root.forward*.116f;
            V mouth=cat.mask.TransformPoint(0,-.091f,.17f);
            float amount=1-S(t,5.74f,8.42f)+S(t,31.1f,32.11f);
            fish.localScale=V.one*amount;
            Show(fish,amount>.001f);
            fish.position=V.Lerp(hand,mouth,serve)+Y*(.16f*Arc(serve));
            fish.rotation=Quaternion.Slerp(a.root.rotation,cat.root.rotation,serve);
            KeepFishClear(a);return;
        }
        fish.localScale=V.one;
        float take=game?0:Pulse(t,4.77f,5.31f,12,12.74f);
        fish.position=V.Lerp(a.Palm()+a.root.forward*.104f,cat.mask.TransformPoint(0,-.091f,.172f),take)+Y*.075f*Sin(PI*take);
        if(game)fish.position+=a.root.forward*.108f+Y*(.023f+pounce*.092f);
        fish.rotation=Quaternion.Slerp(a.root.rotation,cat.root.rotation,take)*Quaternion.Euler(0,0,10*Sin(seconds*8));
        KeepFishClear(a);
    }
}
