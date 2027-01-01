using System;
using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    [Serializable] public class Counter {
        public MeshFilter stand;
        public Mesh full,empty;
        public Transform[] goods;
    }
    [Serializable] public class Byway {
        public V[] points;
        [NonSerialized] public float[] span;
    }
    public Counter[] stalls;
    public Byway[] alternate;
    public ParticleSystem[] flues;
    public CinderRoutine[] bench;
    public V[] napSpots,fireplaces;
    public V perch;
    public Transform fare,journal,bag;
    public Transform[] quilts;
    public Transform[] kindling;

    static readonly int Village=Shader.PropertyToID("_CinderEvening");
    float[] smokeRate;
    float nightSeconds,trading,perched;
    float lastStock=-1,smokeTick;
    int seed,dayIndex;
    V previousPlayer;
    float approach;
    public bool Helping{get;private set;}
    public bool Sheltered=>perched>.98f;
    float Variant(int group,int lap){
        // Reproducible within the day. A new morning changes the errands.
        float f=Sin((seed%971)*.17f+group*57.4f+lap*17.622f+dayIndex*93.34f)*4523.312f;
        return f-Floor(f);
    }
    void OnEnable(){
        if(!Application.isPlaying||stalls==null)return;
        lastStock=-1;
        PrepareStories();
        seed=Environment.TickCount;
        smokeRate=new float[flues.Length];
        for(int i=0;i<flues.Length;i++)smokeRate[i]=flues[i].emission.rateOverTimeMultiplier;
        foreach(var s in stalls)s.stand.sharedMesh=s.empty;
    }
    void OnDisable(){
        if(!Application.isPlaying||smokeRate==null)return;
        HideStories();
        foreach(var s in stalls){
            if(s.stand)s.stand.sharedMesh=s.full;
            foreach(var t in s.goods)Show(t,false);
        }
        for(int i=0;i<flues.Length;i++)if(flues[i]){
            var em=flues[i].emission;em.rateOverTimeMultiplier=smokeRate[i];
        }
        Shader.SetGlobalVector(Village,Vector4.zero);
    }
    void ResetDay(int part){
        lastStock=-1;smokeTick=0;nightSeconds=0;trading=part<=1?1:0;
        previousPlayer=town.player.position;approach=0;
        perched=part==3?1:0;
        foreach(var b in alternate)if(b.points!=null&&b.points.Length>1)b.span=Distances(b.points);
        Helping=false;
    }
    // Shared beats follow the same clock even when the two neighbours
    // have different walking styles. A pause is only inserted at rest.
    float BeatRate(int i){
        int id=Min(i,Partner(i));
        if(id==2||id==13)return 1;
        float t=beats[id];
        return 1+.066f*Sin(t*.74f+id)+.061f*Sin(t*.29f+id*2)+.12f*(Variant(id,0)-.5f);
    }
    void SelectLane(int i,Neighbour a){
        var side=alternate[i];if(side.span==null||a.distance>.03f)return;
        float cycle=i==14?28:RoundTime(period);
        int lap=FloorToInt((beats[i]+.35f)/cycle);
        bool detour=Variant(Min(i,Partner(i)),lap)>.45f;
        a.track=detour?side.points:a.lane;
        a.lengths=detour?side.span:a.main;
    }
    void VillageLife(float dt){
        if(!Application.isPlaying)return;
        if(period==3)nightSeconds+=dt;
        else nightSeconds=MoveTowards(nightSeconds,0,dt*28);
        trading=MoveTowards(trading,period<2?1:0,dt*.177f);
        if(lastStock!=trading)for(int i=0;i<stalls.Length;i++){
            var s=stalls[i];
            for(int j=0;j<s.goods.Length;j++){
                var t=s.goods[j];
                float stock=S(trading,.088f*i+.179f*j,.38f+.088f*i+.179f*j);
                Show(t,stock>.001f);
                if(stock>0){
                    // Lift from behind the counter before sliding over the lip.
                    float back=1-S(stock,.32f,.96f);
                    float height=-1.23f*(1-S(stock,0,.32f))+.159f*Pulse(stock,.14f,.32f,.74f,1);
                    t.position=s.stand.transform.TransformPoint(0,height,1.16f*back);
                }
            }
        }
        lastStock=trading;
        Shader.SetGlobalVector(Village,new Vector4(nightSeconds,period==3?1:0,dayIndex,1));
        if((smokeTick-=dt)<=0){
          smokeTick=.18f;
          for(int i=0;i<flues.Length;i++){
            float wave=Sin(seconds*.24f+4.6f*i)+.51f*Sin(seconds*.49f+2.31f*i);
            float sleeping=S(nightSeconds,2+i*.77f,9+i*.77f);
            float rate=Lerp(.035f,1.23f,S(wave,-.81f,.37f))*(1-sleeping*(i%5==0?.25f:.98f));
            var em=flues[i].emission;em.rateOverTimeMultiplier=smokeRate[i]*rate;
          }
        }
        foreach(var sitter in bench)if(sitter.enabled){
            float t=seconds+(sitter.duty==CinderRoutine.Duty.Rest?0:4.33f);
            float rest=Pulse(Repeat(t,23),6,7,13,14.45f);
            sitter.head.localRotation*=Quaternion.Euler(13*rest,7*Sin(t*.6f),-9*rest);
            sitter.eyes.localScale=new V(1,Min(sitter.eyes.localScale.y,1-.94f*rest),1);
        }
        float speed=dt<=0?0:V.Distance(previousPlayer,town.player.position)/dt;
        approach=MoveTowards(approach,speed>3.6f&&speed<14?1:0,dt*9);
        previousPlayer=town.player.position;
        Payment();
    }
    // Keep the load clear of the tunic when the elbows fold during a stride.
    static void InFront(Neighbour a,Transform item,float radius){
        V local=a.root.InverseTransformPoint(item.position);
        if(local.z>=radius||Abs(local.x)>.4f)return;
        local.z=radius;
        item.position=a.root.TransformPoint(local);
    }
    void KeepFishClear(Neighbour a){
        // Follow the nearest part of the fish as it turns from paw to hand.
        V axis=V.ProjectOnPlane(fish.right,Y).normalized;
        V fromBody=V.ProjectOnPlane(fish.position-V.Lerp(a.body.position,a.head.position,.79f),Y);
        V near=fromBody-axis*Clamp(V.Dot(fromBody,axis),-.255f,.188f);
        float separation=.307f*a.root.lossyScale.x;
        if(near.sqrMagnitude<separation*separation)
            fish.position+=(near.sqrMagnitude>.0001f?near.normalized:a.root.forward)*(separation-near.magnitude);
    }
    bool Wrap(float time)=>Variant(16,FloorToInt(time/23))>.48f;
    void Parcel(Neighbour a,float amount){
        Show(bag,amount>.01f);
        if(amount<=.01f)return;
        bag.localScale=V.one*amount;
        bag.SetPositionAndRotation((a.Palm()+a.Palm(false))*.5f+a.root.forward*.128f+Y*.052f,a.root.rotation);
        InFront(a,bag,.343f);
    }
    void Payment(){
        var cook=folk[15];var patron=folk[16];
        float t=Repeat(beats[15],23);
        bool pay=cook.working&&patron.working&&t>=5.85f&&t<=7.8f;
        Show(fare,pay);
        if(!pay)return;
        float u=S(t,6.37f,7.19f);
        fare.position=V.Lerp(patron.Palm(false),cook.Palm(false),u)+Y*(.043f+.074f*Sin(PI*u));
        fare.rotation=patron.root.rotation*Quaternion.Euler(45+360*u,30,5);
    }
    void Surprise(Neighbour a,ref PoseKey k,float dt){
        V d=town.player.position-a.root.position;
        float dist=d.sqrMagnitude;
        if(dist<6.2f&&dist>1.3f&&approach>.44f&&a.alarm<=-4&&
            V.Dot(town.player.forward,d.normalized)<-.62f)a.alarm=1;
        a.alarm=Max(-5,a.alarm-dt);
        if(a.alarm<=0)return;
        float w=Pulse(a.alarm,0,.52f,.84f,1);
        k.nod-=16*w;k.lean+=w*8;
        k.turn=LerpAngle(k.turn,Clamp(V.SignedAngle(a.root.forward,d,Y),-49,49),w);
        if(k.left>-25)k.left-=65*w;
    }
    // Enter the bunk from the foot side of the ladder. The feet turn into
    // the bed only once the head has cleared the upper frame.
    bool AtBed(Neighbour a,int i,float dt,bool goingOut){
        if(i!=12&&i!=13)return false;
        bool settle=period==3&&!goingOut&&a.travel>=a.stairs[^1]-.001f;
        if(!settle&&a.lie<=0){
            Show(quilts[i-12],false);
            return false;
        }
        float goal=settle?1:0;
        a.lie=dt<=0?goal:MoveTowards(a.lie,goal,dt/2.86f);
        float t=a.lie;
        a.phase=a.pace=a.gaze=a.greeting=0;
        a.offset=V.zero;
        Show(a.tool,false);
        V start=a.home[^1],bed=napSpots[i];
        // Plant the hips on the edge, then bring both boots onto the
        // mattress. Stay low under the upper bunk and turn past the ladder.
        float lift=S(t,.14f,.39f),settled=S(t,.52f,.9f);
        float sit=Pulse(t,.08f,.138f,.17f,.29f),rest=S(t,.58f,.95f);
        float turn=S(t,.024f,.31f);
        float recline=Lerp(i==13?73:12,90,S(t,.54f,.838f))*S(t,i==13?.166f:.19f,i==13?.37f:.409f);
        float yaw=a.indoors+180*turn-90*S(t,.586f,.851f);
        var room=Turn(a.indoors-90);
        var orientation=Turn(yaw)*Quaternion.Euler(-recline,0,0);
        float height=.224f*a.root.lossyScale.y;
        V hip=V.Lerp(start+Y*height,bed+room*new V(-.745f,-.058f,-.79f),lift);
        hip+=Y*(.111f*Sin(PI*lift)-.029f*sit+.058f*Pulse(t,.194f,.274f,.302f,.379f));
        hip=V.Lerp(hip,bed+room*new V(0,0,height),settled);
        hip+=room*new V(.122f*Pulse(t,.53f,.66f,.68f,.816f),.032f*Sin(PI*settled),0);
        a.root.SetPositionAndRotation(hip-orientation*Y*height,orientation);
        float breathing=Sin(seconds*1.83f+i);
        // Rest the loose tip of the hood alongside the pillow.
        float sideRest=i==13?S(t,.121f,.299f):S(t,.546f,.798f);
        a.body.localPosition=new V(0,.224f,rest*(.032f+.005f*breathing));
        a.body.localRotation=Quaternion.Euler(7*sit,0,0);
        a.head.localRotation=Quaternion.Euler(6+4*rest+1.4f*rest*breathing,(i==13?61:64)*sideRest,0);
        a.eyes.localScale=new V(1,1-.976f*rest,1);
        float push=Pulse(t,.121f,.371f,.498f,.75f);
        float reach=Pulse(t,.178f,.314f,.385f,.617f);
        for(int j=0;j<2;j++){
            int side=j==0?-1:1;
            var arm=j==0?a.left:a.right;
            arm.localPosition=new V(side*.182f,.105f,.014f);
            arm.localRotation=Quaternion.Euler(-17+67*reach-31*push,0,side*(13+22*push));
            a.legs[j].localPosition=new V(side*.092f,.224f,0);
            float swing=Pulse(t,.28f,.39f,.541f,.744f);
            float kick=(recline-71+7*side*Cos(26*t))*swing-27*sit;
            a.legs[j].localRotation=Quaternion.Euler(kick,0,side*5*rest);
            a.boots[j].localPosition=new V(0,-.163f,0);
            a.boots[j].localRotation=Quaternion.Euler(-kick*.64f,0,0);
        }
        float tuck=S(t,.834f,1);
        var quilt=quilts[i-12];
        Show(quilt,tuck>.002f);
        if(tuck>0)quilt.localScale=new V(1,tuck*(1+.011f*breathing),1);
        return true;
    }
    void Indoors(Neighbour a,int i,bool inside,ref PoseKey k){
        float t=seconds+i*3.56f;
        if(i==8&&inside){
            k.left=k.right=-71;k.turn=6*Sin(t*1.19f);k.nod=18+4*Cos(t*1.28f);
            k.attention=.57f;k.sleep=0;k.reach=.04f;
        }
        if((i==0||i==9)&&inside){
            float toss=Pulse(Repeat(t,18),2,3.6f,4.1f,5.4f);
            k.bow=18*toss;k.nod=11;k.right=k.left=-52-28*toss;
            k.sleep=0;k.attention=.4f;
            if(period==3){
                float warm=Pulse(Repeat(t,18),6,7.4f,12.83f,14.43f);
                k.right+=warm*(-20+10*Sin(8*t));k.left-=warm*(21+10*Sin(8*t));
                k.lOut=k.rOut=-21*warm;k.reach=.061f*warm;
                k.nod+=warm*7;k.bow+=warm*9;k.sleep=.85f*warm;
                if(i==0&&AtFire){
                    float talk=Pulse(Conversation,11.42f,12.05f,15.44f,16.3f);
                    float listen=Pulse(Conversation,7.41f,8.24f,10.81f,11.83f);
                    k.turn=-51*(talk+listen);k.twist=-19*(talk+listen);
                    k.sleep=0;k.bow=6*listen-7*talk;
                    k.nod+=9*Sin(t*7)*listen;k.left-=47*talk;k.lOut+=61*talk;
                }
            }
        }
    }
    void HouseProps(Neighbour a,int i,bool inside){
        if(i==8){
            Show(journal,inside);
            if(inside)journal.SetPositionAndRotation((a.Palm()+a.Palm(false))*.5f+a.root.forward*.085f,
                    a.root.rotation*Quaternion.Euler(-29,0,0));
        }
        if(i!=0&&i!=9)return;
        Transform log=kindling[i==0?0:1];
        float t=Repeat(seconds+i*3.56f,18);
        Show(log,inside&&t<5.7f);
        if(!inside)return;
        float slide=S(t,3,4.12f);
        V hands=(a.Palm()+a.Palm(false))*.5f+a.root.forward*.086f;
        log.position=V.Lerp(hands,fireplaces[i],slide)+Y*(.164f*Sin(PI*slide));
        log.rotation=a.root.rotation*Quaternion.Euler(0,0,17*slide);
        log.localScale=V.one*(1-S(t,4.8f,5.7f));
    }
}
