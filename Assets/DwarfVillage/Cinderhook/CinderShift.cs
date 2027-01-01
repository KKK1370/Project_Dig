using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

// Commutes are pre-sampled on the village's stone, stair treads and indoor
// floors. The character stays in the same scene and follows the path both ways.
[DefaultExecutionOrder(-300)]
public sealed class CinderShift : MonoBehaviour {
    public CinderVillageTime town;
    public Behaviour job;
    public Transform body,head,eyes,left,right,lLeg,rLeg,lBoot,rBoot,prop,gear;
    public int number;
    public V[] path;
    public bool early,cook,endTrail;
    public bool reading;
    public V pot;
    public float finish,start,turn;
    public int supperIndex;
    public Transform bread;
    public float meet,toastYaw;
    public bool AtSupper=>supperIndex>0&&trip!=null&&Abs(progress-cumulative[supperIndex])<.002f&&town.Hour>=meet&&town.Hour<finish;
    Quaternion jobFacing;
    Quaternion[] rest;
    V[] local;
    Transform[] rig;
    CinderWalker walker;
    V[] trip;
    float progress,phase,attention,drag;
    int segment;
    float[] cumulative;
    public bool Home=>trip!=null&&progress>=cumulative[^1]-.001f;
    public bool Outside=>trip==null;
    public float Distance=>progress;
    public bool WantsHome(float h)=>h>=(supperIndex>0?meet:finish)||h<start||(early&&h>=9.5f&&h<15);
    void Awake(){
        rig=new[]{lLeg,rLeg,lBoot,rBoot,head,body,left,right};
        rest=new Quaternion[rig.Length];local=new V[rig.Length];
        walker=job as CinderWalker;
    }
    [System.NonSerialized] public CinderCompany company;
    public void Hearth(V point,V fire){
        var route=new V[path.Length+2];
        path.CopyTo(route,0);
        route[^2]=new V(path[^1].x,path[^1].y,point.z+.38f);
        route[^1]=point;
        path=route;
        turn=Atan2(fire.x-point.x,fire.z-point.z)*Rad2Deg;
    }
    void Start(){
        if(job==town.smith){
            foreach(string n in new[]{"Swage and hot billet","Hammer scatter"})
                transform.Find(n).SetParent(town.transform,true);
        }
        if(WantsHome(town.Hour))Preview(true);
    }
    void Leave(){
        for(int i=0;i<rig.Length;i++){
            rest[i]=rig[i].localRotation;
            local[i]=rig[i].localPosition;
        }
        jobFacing=transform.rotation;job.enabled=false;
        if(gear)gear.gameObject.SetActive(false);
        if(walker){
            var rail=walker.trail;
            int a=0;float best=1e5f;
            for(int k=0;k<rail.Length;k++){
                float gap=(rail[k]-transform.position).sqrMagnitude;
                if(gap<best){best=gap;a=k;}
            }
            int extra=endTrail?rail.Length-1-a:a;
            trip=new V[extra+path.Length+1];
            trip[0]=transform.position;
            for(int k=0;k<extra;k++)trip[k+1]=rail[a+(endTrail?k:-k)];
            path.CopyTo(trip,extra+1);
        }else trip=path;
        cumulative=new float[trip.Length];
        for(int k=1;k<trip.Length;k++)cumulative[k]=cumulative[k-1]+V.Distance(trip[k],trip[k-1]);
        progress=0; segment=0;
        lBoot.localPosition=rBoot.localPosition=-V.up*.163f;
    }
    void AtWork(){
        if(bread)bread.gameObject.SetActive(false);
        transform.SetPositionAndRotation(trip[0],jobFacing);
        for(int i=0;i<rig.Length;i++)rig[i].SetLocalPositionAndRotation(local[i],rest[i]);
        eyes.localScale=V.one;
        if(gear)gear.gameObject.SetActive(true);
        if(prop)prop.gameObject.SetActive(false);
        trip=null;job.enabled=true;
    }
    public void Preview(bool home){
        if(!home){if(!Outside)AtWork();return;}
        if(Outside)Leave();
        if(supperIndex>0&&town.Hour>=meet&&town.Hour<finish){
            progress=cumulative[supperIndex];
            transform.SetPositionAndRotation(trip[supperIndex],Quaternion.Euler(0,toastYaw,0));Supper(1);return;
        }
        progress=cumulative[^1];
        transform.SetPositionAndRotation(trip[^1],Quaternion.Euler(0,turn,0));Inside(1);
    }
    static float Beat(float t,float start,float rise,float end,float fall){
        return SmoothStep(0,1,InverseLerp(start,rise,t))*(1-SmoothStep(0,1,InverseLerp(end,fall,t)));
    }
    void Supper(float dt){
        transform.rotation=Quaternion.RotateTowards(transform.rotation,Quaternion.Euler(0,toastYaw,0),dt*243);
        float t=company?company.VillageSeconds:Time.timeSinceLevelLoad;
        int seat=number==2?0:number==9?1:number==3?2:3;
        bool speak=FloorToInt(t/2.7f)%4==seat;
        float circle=company&&company.Gathering(FloorToInt(t/21.6f))?Beat(Repeat(t,21.6f),11.5f,12.47f,19.69f,21):0;
        // The four seats answer in order, then raise their bread or cup together.
        float meal=Repeat(t,21.6f);
        float cheer=Beat(meal,8.6f,9.32f,10.15f,11.32f);
        float lift=Max(cheer,SmoothStep(0,1,Clamp01((Sin(1.38f*t+number*1.61f)-.4f)*2)));
        lift*=1-circle;
        body.localPosition=V.up*(.224f+.006f*Sin(t*3));
        body.localRotation=Quaternion.Euler(1,6*Sin(t+number),0);
        head.localRotation=Quaternion.Euler((speak?6:3)*Sin(t*5)-11*lift,Sin(t*.94f+number)*24,1.3f);
        lLeg.localRotation=rLeg.localRotation=lBoot.localRotation=rBoot.localRotation=Quaternion.identity;
        right.localRotation=Quaternion.Euler(-67-52*lift,0,-12);
        left.localRotation=Quaternion.Euler(Lerp(speak?-68-19*Sin(t*4):-25,-92,cheer),0,
            Lerp(speak?-28:-11,-43,cheer));
        if(circle>0){
            float voice=Beat(Repeat(t,2.7f),0,.43f,2.16f,2.7f);
            float talk=(speak?1:0)*voice*circle;
            body.localRotation=Quaternion.Euler(8*circle-14*talk,17*Sin(t*3)*talk,0);
            left.localRotation=Quaternion.Euler(-23-89*talk,0,-11-33*talk);
            head.localRotation=Quaternion.Euler(9*circle*Sin(6*t),30*Sin(t*1.46f+seat),3*talk);
        }
        if(bread){
            if(!bread.gameObject.activeSelf)bread.gameObject.SetActive(true);
            if(prop.gameObject.activeSelf)prop.gameObject.SetActive(false);
            return;
        }
        if(!prop.gameObject.activeSelf)prop.gameObject.SetActive(true);
        prop.localPosition=new V(.118f,.047f+.092f*lift,.276f+.049f*lift);
        prop.localRotation=Quaternion.Euler(-24*lift,0,0);
    }
    void Inside(float dt){
        if(bread&&bread.gameObject.activeSelf)bread.gameObject.SetActive(false);
        float t=(company?company.VillageSeconds:Time.timeSinceLevelLoad)+number*1.528f;
        if(prop&&!prop.gameObject.activeSelf)prop.gameObject.SetActive(true);
        float f=Sin(t*2.56f),read=Cos(t*.781f);
        V gaze=town.player.position-transform.position;
        float angle=V.SignedAngle(transform.forward,V.ProjectOnPlane(gaze,V.up),V.up);
        attention=MoveTowards(attention,gaze.sqrMagnitude<5&&Abs(angle)<82?1:0,dt*2);
        body.localPosition=V.up*(.224f+.004f*f);
        body.localRotation=Quaternion.Euler(cook?7:2,cook?Sin(t*1.85f)*12:3*read,0);
        bool night=town.Hour>=20.5f||town.Hour<5.8f;
        bool morning=town.Hour>=5.8f&&town.Hour<9.5f;
        float cycle=Repeat(t,18.8f+.61f*(number%6));
        // Home routines keep their own phase. A nearby visitor interrupts a doze.
        float quiet=night&&!cook?Beat(cycle,6,8.51f,12.15f,13.03f)*(1-attention):0;
        float wake=night&&!cook?Beat(cycle,12.96f,13.28f,13.65f,14.52f)*(1-attention):0;
        float cool=morning&&!reading&&!cook?Beat(cycle,1.7f,2.65f,4.73f,5.44f):0;
        float sip=reading||cook?0:SmoothStep(0,1,Clamp01((Sin(t*(.72f+.024f*(number%5)))-.58f)*2.9f));
        sip=Lerp(sip,.65f,cool)*(1-quiet);
        float trace=reading?Beat(cycle,.85f,1.31f,4.3f,5.06f):0;
        head.localRotation=Quaternion.Euler(Lerp(cook?10+4*f:reading?16+3*f:6-15*sip,-18,attention),Lerp(9*read,angle*.74f,attention),2*read);
        eyes.localScale=new V(1,1-.971f*Clamp01(1-Abs(Repeat(t,4.43f)-.1f)/.072f),1);
        left.localRotation=Quaternion.Euler(cook?-123+11*f:-68-49*sip,0,cook?-17+11*read:22);
        right.localRotation=Quaternion.Euler(cook?-18:-68-49*sip,0,cook?14:-22);
        if(!cook){
            head.localRotation*=Quaternion.Euler(quiet*19-wake*16+cool*(7+4*Sin(t*8)),
                trace*14*Sin(t*2.4f),quiet*9);
            eyes.localScale=new V(1,Min(eyes.localScale.y,1-.97f*quiet),1);
            if(reading){
                // Trace a line, lower the book a little while nodding off.
                right.localRotation*=Quaternion.Euler(-trace*18+quiet*11,0,trace*12*Sin(t*2.4f));
                left.localRotation*=Quaternion.Euler(quiet*11,0,0);
                prop.localPosition=new V(0,.031f-.039f*quiet,.29f);
                prop.localRotation=Quaternion.Euler(-29+14*quiet,0,0);
            }
        }
        if(number==31&&company&&company.AtFire){
            float u=company.Conversation;
            float tell=Beat(u,7.41f,8.24f,10.81f,11.83f);
            float listen=Beat(u,11.42f,12.05f,15.44f,16.3f);
            head.localRotation=Quaternion.Euler(6+9*listen*Sin(u*7),42*(tell+listen),2*f);
            body.localRotation=Quaternion.Euler(6*listen-8*tell,19*tell,0);
            left.localRotation=Quaternion.Euler(-62-56*tell,0,-34*tell);
            right.localRotation=Quaternion.Euler(-63,0,-12);
            sip=0;eyes.localScale=V.one;
        }
        if(cook){
            // Keep the end of the long handle outside the sleeve and beard.
            left.localPosition=new V(-.226f,.105f,.061f);
            V bowl=pot+transform.right*(.168f*read)+transform.forward*(.096f*Sin(1.56f*t));
            prop.rotation=Quaternion.LookRotation(bowl-prop.position);
            prop.localScale=new V(1,1,V.Distance(bowl,prop.position)/right.lossyScale.z);
        }else if(!reading){
            prop.localPosition=new V(0,.047f+.092f*sip,.274f+.067f*sip);
            prop.localRotation=Quaternion.Euler(-24*sip,0,0);
        }
        lLeg.localRotation=rLeg.localRotation=lBoot.localRotation=rBoot.localRotation=Quaternion.identity;
    }
    V Sample(float d){
        int i=segment;
        while(i>0&&cumulative[i]>d)i--;
        while(i<trip.Length-2&&cumulative[i+1]<d)i++;
        segment=i;
        return V.Lerp(trip[i],trip[i+1],InverseLerp(cumulative[i],cumulative[i+1],d));
    }
    // While on a break the town animates this rig. Rejoin at the saved
    // path sample, allowing for a walker's variable approach to the lane.
    [System.NonSerialized] public bool onBreak,outingRequested;
    public float JoinDistance(int index)=>cumulative[trip.Length-path.Length+index];
    public void Resume(int index){
        progress=JoinDistance(index);
        segment=trip.Length-path.Length+index;
        lBoot.localPosition=rBoot.localPosition=-V.up*.163f;
        onBreak=false;drag=0;paused=0;
    }
    float paused;
    void Update(){
        if(town.preview)return;
        bool idle=AtSupper||Home&&WantsHome(town.Hour);
        if(idle&&(transform.position-town.player.position).sqrMagnitude>576&&
           (paused+=Time.deltaTime)<.066f)return;
        Tick(paused>0?paused:Time.deltaTime);paused=0;
    }
    public void Tick(float dt){
        if(onBreak)return;
        bool home=WantsHome(town.Hour)&&!outingRequested;
        if(Outside){if(!home)return;Leave();}
        if(AtSupper){Supper(dt);return;}
        if(bread&&bread.gameObject.activeSelf)bread.gameObject.SetActive(false);
        if(home&&Home){
            transform.rotation=Quaternion.RotateTowards(transform.rotation,Quaternion.Euler(0,turn,0),dt*265);
            Inside(dt);return;
        }
        if(prop&&prop.gameObject.activeSelf)prop.gameObject.SetActive(false);
        float sign=home?1:-1;
        var aim=V.ProjectOnPlane(Sample(progress+.17f*sign)-Sample(progress-.17f*sign),V.up);
        if(aim.sqrMagnitude>.00001f)transform.rotation=Quaternion.RotateTowards(transform.rotation,Quaternion.LookRotation(aim),dt*310*town.SkipRate);
        float speed=.936f+.025f*(number%6);
        var delta=town.player.position-transform.position;
        bool blocked=delta.sqrMagnitude<.93f && V.Dot(delta,transform.forward)>.18f;
        drag=blocked?drag+dt:0;
        float travel=dt*speed*town.SkipRate;
        if(blocked&&drag<1.24f||V.Dot(transform.forward,aim.normalized)<.1f&&aim.sqrMagnitude>.00001f)travel=0;
        float stop=supperIndex>0&&town.Hour>=meet&&town.Hour<finish?cumulative[supperIndex]:cumulative[^1];
        float next=Clamp(progress+travel*sign,0,stop);
        int give=company&&travel>0?company.GuestTraffic(transform.position,Sample(next)):1;
        if(give<0){
            next=Clamp(progress-travel*sign,0,stop);
            if(company.GuestTraffic(transform.position,Sample(next))<1)give=0;
        }
        if(give==0)travel=0;else progress=next;
        if(progress<.0001f&&!home){AtWork();return;}
        transform.position=Sample(progress);
        phase+=travel*11.14f;
        float gait=travel>0?Sin(phase):0;
        body.localPosition=V.up*(.224f+.023f*Abs(gait));
        body.localRotation=Quaternion.Euler(4,gait*5,0);
        head.localRotation=Quaternion.Euler(1,-3*gait,0);
        eyes.localScale=V.one;
        left.localRotation=Quaternion.Euler(-8+23*gait,0,-14);
        right.localRotation=Quaternion.Euler(-8-23*gait,0,14);
        lLeg.localRotation=Quaternion.Euler(-32*gait,0,0);
        rLeg.localRotation=Quaternion.Euler(32*gait,0,0);
        lBoot.localRotation=Quaternion.Inverse(lLeg.localRotation);rBoot.localRotation=Quaternion.Inverse(rLeg.localRotation);
    }
}
