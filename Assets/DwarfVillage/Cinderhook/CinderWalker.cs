using UnityEngine;
using static UnityEngine.Mathf;

// A resident follows its own sampled walk, without a rigidbody, a player collider
// or a scene-wide navigation surface. Distances are in metres along the route.
public sealed class CinderWalker : MonoBehaviour
{
    public Transform player, body, head, eyes;
    public Transform[] sleeves=new Transform[2], legs=new Transform[2], shoes=new Transform[2];
    public Vector3[] trail;
    public float stride=.49f, speed=.79f, spacing, start, firstPause;
    public int seed;
    public float Travelled {get; private set;}
    public int Turns {get; private set;}
    public bool AtTerminal=>leaving&&(at<.08f||End-at<.08f);
    System.Random random;
    float at, pace, nextRest, pause, phase, clock, blink, gaze, patience, look, lean;
    int dir=1;
    bool leaving;
    float yieldOffset,side;
    float Yield(float dt,bool blocked,Vector3 face,Vector3 delta,bool near){
        if(side==0&&blocked&&!leaving&&patience<.16f&&Mathf.Abs(yieldOffset)<.01f){
            Vector3 tangent=Vector3.Cross(Vector3.up,face);
            float choice=Vector3.Dot(tangent,delta)>0?-1:1;
            for(int i=0;i<2;i++,choice=-choice){
                var pos=Point(at)+tangent*(choice*.59f);
                if(!Physics.Raycast(pos+Vector3.up*.285f,Vector3.down,out var floor,.54f)||floor.normal.y<.84f)continue;
                if(Mathf.Abs(floor.point.y-Point(at).y)>.1f||floor.collider.name=="Molten runnels")continue;
                if(!Physics.CheckCapsule(pos+Vector3.up*.31f,pos+Vector3.up*.79f,.245f)){side=choice;break;}
            }
        }
        if(!near||delta.sqrMagnitude>2.65f||patience>1.03f||leaving)side=0;
        yieldOffset=MoveTowards(yieldOffset,side*.59f,dt*1.94f);
        return yieldOffset;
    }
    float End=>spacing*(trail.Length-1);
    float Range(float a,float b)=>Lerp(a,b,(float)random.NextDouble());

    Vector3 Point(float along){
        float u=Clamp(along/spacing,0,trail.Length-1);
        int i=Min((int)u,trail.Length-2);
        return Vector3.Lerp(trail[i],trail[i+1],u-i);
    }
    Vector3 Facing(float along){
        var v=Point(along+.285f)-Point(along-.285f);
        v.y=0;
        return v.normalized*dir;
    }
    void Awake(){
        if(trail==null||trail.Length<2||!body||spacing<=0){enabled=false;return;}
        random=new System.Random(seed);
        at=End*start;
        clock=Range(0,7); blink=clock+Range(.7f,4.3f);
        phase=Range(0,2*PI);
        nextRest=Range(3.4f,7.5f);
        pause=firstPause;
        transform.SetPositionAndRotation(Point(at),Quaternion.LookRotation(Facing(at)));
        Pose(0);
    }
    [System.NonSerialized] public CinderVillageTime skyClock;
    [System.NonSerialized] public CinderCompany company;
    float sky,poseTime,guestWait;
    void Update(){Advance(Time.deltaTime);}

    public void Advance(float dt){
        if(dt<=0)return;
        clock+=dt;
        var face=Facing(at);
        var d=player?player.position-transform.position:Vector3.one*100;
        bool near=Abs(d.y)<1.36f;
        d.y=0;
        float forward=Vector3.Dot(face,d);
        bool blocked=near&&forward>0 && forward<1.16f && Abs(Vector3.Dot(Vector3.Cross(Vector3.up,face),d))<.66f;
        patience=blocked?patience+dt:0;
        if(patience>1.38f && !leaving){
            patience=0;
            leaving=true;
            pause=.3f;
        }
        pause-=dt;
        if(leaving&&pause<=0){
            dir=-dir;leaving=false;face=Facing(at);
            Turns++;
        }
        float give=Yield(dt,blocked,face,d,near);
        bool waiting=pause>0||blocked||Abs(give)>.01f;
        var aim=Quaternion.LookRotation(face);
        transform.rotation=Quaternion.RotateTowards(transform.rotation,aim,dt*224);
        float room=dir>0?End-at:at;
        float goal=waiting?0:speed*Clamp01((Vector3.Dot(transform.forward,face)-.3f)*1.9f)*Clamp01(room/.21f);
        pace=MoveTowards(pace,goal,dt*3.5f);
        float dist=Min(pace*dt,room);
        float oldAt=at;
        at=Clamp(at+dir*dist,0,End);
        var stepAt=Point(at)+Vector3.Cross(Vector3.up,face)*give;
        if(Abs(give)>.02f&&Physics.Raycast(stepAt+Vector3.up*.24f,Vector3.down,out var ground,.49f))stepAt.y=ground.point.y+.011f;
        if(company&&company.GuestTraffic(transform.position,stepAt)<1){
            at=oldAt;dist=pace=0;
            guestWait+=dt;
            if(guestWait>.86f&&!leaving){pause=.21f;leaving=true;guestWait=0;}
        }else{
            if(dist>0)guestWait=0;
            transform.position=stepAt;
        }
        Travelled+=dist;
        nextRest-=dist;
        if(!leaving&&room-dist<.012f){
            pause=Range(1.0f,3.9f);
            leaving=true;
            nextRest=Range(4.7f,9.2f);
            lean=Range(-34,34);
        }else if(!leaving&&nextRest<=0&&room>1.3f){
            pause=skyClock&&skyClock.Hour>20?Range(6.1f,9.3f):Range(1.2f,3.6f);
            nextRest=Range(5.4f,10.8f);
            lean=Range(-45,45);
        }
        float yaw=Vector3.SignedAngle(transform.forward,d,Vector3.up);
        bool interested=near&&d.sqrMagnitude<6.7f&&Abs(yaw)<101;
        gaze=MoveTowards(gaze,interested?1:0,dt*3.7f);
        float target=interested?Clamp(yaw,-50,50):(waiting?lean:6*Sin(clock*1.82f));
        look=MoveTowardsAngle(look,target,dt*112);
        phase=Repeat(phase+dist*2*PI/(stride*transform.localScale.y),2*PI);
        if(skyClock){
            float wish=skyClock.Hour>20&&waiting&&!blocked&&pause>.64f&&!interested?1:0;
            sky=MoveTowards(sky,wish,dt*1.51f);
        }
        poseTime+=dt;
        if(d.sqrMagnitude>484&&poseTime<(d.sqrMagnitude>1600?.080f:.032f))return;
        poseTime=0;
        Pose(pace/speed);
        if(sky>.001f){
            body.localRotation*=Quaternion.Euler(-12*sky,0,0);
            head.localRotation*=Quaternion.Euler(-37*sky,12*Sin(clock)*sky,0);
            float point=sky*SmoothStep(0,1,InverseLerp(-.38f,.36f,Sin(clock*1.34f)));
            sleeves[1].localRotation*=Quaternion.Euler(-132*point,0,23*point);
        }
    }
    void Pose(float motion){
        if(clock>blink+.17f)blink=clock+Range(2.15f,5.7f);
        float lid=Clamp01(1-Abs((clock-blink)/.076f));
        eyes.localScale=new Vector3(1,1-.963f*lid,1);
        float breath=Sin(clock*2.6f);
        float strideWave=Cos(phase)*motion;
        float bounce=.023f*Abs(Sin(phase))*motion;
        body.localPosition=new Vector3(.012f*strideWave,.224f+.005f*breath+bounce,0);
        body.localRotation=Quaternion.Euler(3.6f*motion,-5.5f*strideWave,3*strideWave);
        head.localRotation=Quaternion.Euler(-19*gaze+2.2f*breath-2*motion,look+3*strideWave,2.35f*Sin(.97f*clock)-1.8f*strideWave);
        for(int i=0;i<2;i++){
            float s=i==0?-1:1;
            float swing=Sin(phase)*s;
            float push=-Cos(phase)*s*motion;
            float lift=Max(0,swing)*motion;
            // Counter-swing arms and lift only the foot in its recovery phase.
            sleeves[i].localRotation=Quaternion.Euler(24*push-6+breath*2,0,s*(12+motion*4));
            legs[i].localRotation=Quaternion.Euler(-36*push-12*lift,0,0);
            shoes[i].localRotation=Quaternion.Euler(36*push+24*lift,0,0);
            // The grounded shoe travels backwards at the body's speed.
            float cycle=Repeat(phase/(2*PI)+(i==0?.5f:0),1);
            float stance=cycle<.5f?SmoothStep(-.25f,.25f,cycle*2):.75f-cycle;
            float ahead=stance*stride*motion;
            float grade=(Point(at+dir*ahead).y-transform.position.y)/transform.localScale.y;
            var boot=legs[i].localPosition+new Vector3(0,-.163f+lift*.074f+grade,ahead);
            shoes[i].position=transform.TransformPoint(boot);
        }
    }
}
