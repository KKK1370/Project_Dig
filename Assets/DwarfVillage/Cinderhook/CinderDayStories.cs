using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    // Additional objects belong only to this instance of the village.
    // Reuse the original meshes without moving anything in the stalls or homes.
    Transform luckyPenny,storyBook,eveningLamp,moth;
    Mesh wingMesh;
    float storyTime;
    bool storyReady;

    Transform CopyProp(Transform original,string label){
        var copy=new GameObject(label);
        copy.SetActive(false);
        copy.layer=original.gameObject.layer;
        copy.transform.SetParent(transform,false);
        copy.AddComponent<MeshFilter>().sharedMesh=original.GetComponent<MeshFilter>().sharedMesh;
        copy.AddComponent<MeshRenderer>().sharedMaterial=original.GetComponent<MeshRenderer>().sharedMaterial;
        return copy.transform;
    }
    void PrepareStories(){
        if(!Application.isPlaying||luckyPenny)return;
        Tools();
        luckyPenny=CopyProp(fare,"Lucky penny");
        storyBook=CopyProp(journal,"Tales of the mountain");
        eveningLamp=CopyProp(folk[14].tool,"Market closing lamp");
        MakeMoth();
    }
    void HideStories(){
        Show(packet,false);Show(trunk,false);Show(specimen,false);Show(stone,false);Show(pick,false);
        Show(luckyPenny,false);Show(storyBook,false);
        Show(eveningLamp,false);Show(moth,false);
    }
    void OnDestroy(){
        if(wingMesh)Destroy(wingMesh);
        ReleaseTool(specimen);ReleaseTool(stone);ReleaseTool(pick);ReleaseTool(trunk);ReleaseTool(packet);
    }
    // A play break takes place only at the paired footprints in the court.
    // Keep the fraction of a lap across breakfast -> noon, even on the long loop.
    static float BreakTime(int part)=>part==0?7.8f:11.7f;
    static float RunTime(int part)=>part==0?15:10.2f;
    static float RoundTime(int part)=>BreakTime(part)+RunTime(part)+3.1f;
    static float NewLap(float beat){
        float t=Repeat(beat,RoundTime(0))-BreakTime(0);
        if(t<0)return 0;
        return BreakTime(1)+(t<=15?t*10.2f/15:10.2f+t-15);
    }

    static float Arc(float u)=>4*u*(1-u);
    void PlayBreak(Neighbour a,int i,float phase,ref PoseKey k,ref float yaw){
        bool first=i==5;
        yaw=Facing(folk[first?6:5].lane[0]-a.lane[0]);
        float t=phase-(first?0:.29f);
        if(period==0){
            // One starts a stretch and the other copies a moment later.
            float stretch=Pulse(t,.2f,1.38f,3.23f,4.2f);
            float bend=Pulse(t,1.19f,1.68f,1.91f,2.33f)-Pulse(t,2.33f,2.75f,3.1f,3.52f);
            float bounce=0,low=0;
            for(int n=0;n<2;n++){
                float since=t-4.89f-1.12f*n;
                low+=Pulse(since,-.41f,-.15f,-.10f,.04f)+.69f*Pulse(since,.3f,.45f,.49f,.68f);
                bounce+=Arc(Clamp01(since/.37f));
            }
            float set=Pulse(t,6.73f,7,7.2f,7.48f);
            k.left=k.right=-11-14*stretch-23*bounce+18*low;
            k.lOut=k.rOut=119*stretch+93*bounce;
            k.nod=-18*stretch+9*low-12*bounce;
            k.bow=14*low+12*set;k.lean=16*bend;
            k.squat=.067f*low+.035f*set;
            k.sleep=.87f*stretch;
            return;
        }
        Appraise(first,phase,ref k);
    }
    void PlayHop(Neighbour a,int i,float time){
        if(period!=0)return;
        float t=Repeat(time,RoundTime(0))-(i==5?0:.29f)-4.89f;
        float y=.108f*(Arc(Clamp01(t/.37f))+Arc(Clamp01((t-1.12f)/.37f)));
        a.root.position+=Y*y;
    }
    // The same two neighbours meet outside after lunch and again before dark.
    // The coin belongs to the player who tossed it, including the catch.
    static float CoinStart(int n)=>8.79f+n*4.02f;
    static void PennyGame(bool second,float t,ref PoseKey k){
        k.left=k.right=-18;k.turn=(second?1:-1)*9*Sin(2*t);
        for(int n=0;n<2;n++){
            float d=t-CoinStart(n);
            float flip=Arc(Clamp01(d/.83f));
            float look=Pulse(d,-.85f,-.44f,1.63f,2.07f);
            k.nod+=(second?11:9)*look-39*flip;
            if(second==(n==1)){
                float ready=Pulse(d,-1.04f,-.42f,1.7f,2.42f);
                float toss=Pulse(d,-.19f,.08f,.13f,.5f);
                float dip=Pulse(d,-.53f,-.24f,-.17f,0)+Pulse(d,.73f,.96f,1.04f,1.35f);
                k.reach+=.086f*ready;
                k.right-=48*ready+32*toss-16*dip;
                k.bow+=8*dip-7*toss;
                k.twist+=(second?-8:8)*ready;
                k.rOut+=8*ready;
            }else{
                float surprise=Pulse(d,.93f,1.25f,1.55f,2.12f);
                k.left-=55*surprise;k.right-=61*surprise;
                k.rOut+=28*surprise;k.lOut+=28*surprise;
                k.bow+=7*look-14*surprise;
                k.nod+=7*Sin(d*11)*surprise;
            }
        }
        if(second){(k.right,k.left)=(k.left,k.right);(k.rOut,k.lOut)=(k.lOut,k.rOut);}
        k.attention=t<1||t>23?.6f:0;
    }
    void Penny(){
        float t=Repeat(beats[3],40);
        int n=t<11.3f?0:1;
        float d=t-CoinStart(n);
        float amount=Pulse(d,-.87f,-.49f,1.54f,2.16f);
        bool on=period==1&&folk[3].working&&folk[4].working&&amount>.001f;
        Show(luckyPenny,on);if(!on)return;
        var a=folk[3+n];
        float u=Clamp01(d/.83f);
        V palm=a.Palm(n==0)+a.root.forward*.048f+Y*.063f;
        luckyPenny.SetPositionAndRotation(palm+Y*(.88f*Arc(u)),
            a.root.rotation*Quaternion.Euler(720*u+11,0,19*Sin(PI*u)));
        luckyPenny.localScale=V.one*(1.22f*amount);
        InFront(a,luckyPenny,.295f);
    }

    void StoryClock(int part,float dt,float now){
        bool Back(Neighbour a)=>!a.working&&a.travel>=a.stairs[^1]-.001f;
        storyReady=part==3&&Back(folk[3])&&Back(folk[4]);
        if(!storyReady)storyTime=0;
        else storyTime=dt<=0?now:storyTime+dt;
    }
    void InnAtHome(int i,float time,ref PoseKey k){
        k.attention=.3f;k.sleep=0;k.lean=0;
        if(period==0){
            float u=Repeat(time,19);
            float stretch=Pulse(u,1,2.56f,4.34f,5.8f);
            float brush=Pulse(u,6.75f,7.71f,10.7f,11.6f);
            k.left=-13-71*stretch-35*brush;
            k.right=-11-65*stretch-(77+14*Sin(8*u))*brush;
            k.lOut=k.rOut=77*stretch-8*brush;
            k.turn=11*Sin(time*.77f);
            k.lean=9*Sin(1.8f*time)*stretch;k.nod=-24*stretch+13*brush;k.sleep=stretch;
            return;
        }
        if(!storyReady)return;
        float t=Repeat(storyTime,21);
        float tell=Pulse(t,2,3.3f,5,5.78f)+Pulse(t,12,12.8f,13.73f,15);
        float answer=Pulse(t,5.11f,5.98f,7,7.86f)+Pulse(t,14.33f,15.3f,16.65f,17.5f);
        k.attention=.12f;
        if(i==3){
            float open=Pulse(t,0,1.4f,18.7f,20.81f);
            k.left=-22-51*open;k.right=k.left-47*tell;
            k.lOut=-10*open;k.rOut=-10*open+27*tell;
            k.reach=.068f*open;k.nod=13*open-20*tell;
            k.turn=7*Sin(t*2.1f)-15*tell;
            k.bow=6-13*tell;k.twist=-7*tell;
        }else{
            float yawn=Pulse(t,17.2f,18.36f,19.54f,20.84f);
            k.left=-18-64*answer;k.right=-16-51*answer-93*yawn;
            k.turn=9*Sin(t*.79f);k.bow=9*tell-8*answer;
            k.nod=7-13*tell+10*answer*Sin(8*t)-23*yawn;
            k.lean=7*answer+8*yawn;k.sleep=yawn;k.lOut=16*answer;
        }
    }
    void Reading(){
        float t=Repeat(storyTime,21);
        float amount=Pulse(t,.22f,1.04f,18.92f,20.61f);
        Show(storyBook,storyReady&&amount>.001f);
        if(!storyReady||amount<=.001f)return;
        var a=folk[3];
        V hand=a.Palm(false);
        storyBook.SetPositionAndRotation(hand+a.root.right*.111f+a.root.forward*.124f+Y*.012f,
            a.root.rotation*Quaternion.Euler(-28+7*Sin(t*1.35f),6*Sin(t),0));
        storyBook.localScale=V.one*amount;
        InFront(a,storyBook,.356f);
    }
    // A traveller stops to look under a lantern. The moth circles, alights
    // on the other mitten, then leaves before the next leg of the patrol.
    Transform wingL,wingR;
    void MakeMoth(){
        moth=new GameObject("Wicks visitor").transform;
        moth.SetParent(transform,false);
        moth.gameObject.SetActive(false);
        var lamp=folk[14].tool;
        V[] v={V.zero,new V(.071f,0,.059f),new V(.094f,0,.027f),new V(.069f,0,-.009f),
               new V(.066f,0,-.044f),new V(.036f,0,-.061f),new V(.004f,.008f,-.016f)};
        var ivory=new Color32(255,232,136,23);
        var honey=new Color32(251,142,44,23);
        var amber=new Color32(242,110,22,23);
        wingMesh=new Mesh{name="Hearth moth wing"};
        wingMesh.vertices=v;
        wingMesh.colors32=new[]{amber,ivory,ivory,honey,honey,ivory,amber};
        wingMesh.triangles=new[]{0,1,2,0,2,3,0,3,6,6,3,4,6,4,5,2,1,0,3,2,0,6,3,0,4,3,6,5,4,6};
        wingMesh.normals=new[]{Y,Y,Y,Y,Y,Y,Y};
        Transform Wing(string label){
            var g=new GameObject(label);
            g.transform.SetParent(moth,false);g.layer=lamp.gameObject.layer;
            g.AddComponent<MeshFilter>().sharedMesh=wingMesh;
            var r=g.AddComponent<MeshRenderer>();
            r.sharedMaterial=lamp.GetComponent<MeshRenderer>().sharedMaterial;
            r.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            return g.transform;
        }
        wingL=Wing("Amber L");wingR=Wing("Amber R");
    }
    void Watch(float t,ref PoseKey k){
        if(period==2){
            float signal=Pulse(t,12.46f,13.31f,14.55f,15.56f);
            k.lOut=31*signal;k.left-=signal*(111+16*Sin(t*8));k.nod=-28*signal;
            k.right-=41*signal;
            return;
        }
        float listen=Pulse(t,9.44f,10.71f,16.85f,17.92f);
        float hand=Pulse(t,11.96f,13.44f,16.54f,17.54f);
        float follow=Pulse(t,11.9f,13.6f,16.21f,17.37f);
        k.attention=.83f*(1-listen);
        k.turn=Lerp(k.turn,24+9*Sin(t*3.12f)-55*follow,listen);
        k.nod=5*listen+11*follow-29*Pulse(t,16.32f,17.2f,17.81f,18.24f);
        k.right=-42-51*listen;k.rOut=14+14*listen;
        k.left=-12-75*hand;k.lOut=31*hand;
        k.reach=.079f*listen;k.bow=5*hand;
    }
    void Visitor(){
        var a=folk[14];
        float t=Repeat(beats[14],28);
        float amount=Pulse(t,10.31f,11.05f,17.85f,18.27f);
        Show(moth,period==3&&a.working&&amount>0);
        if(period!=3||!a.working||amount<=0)return;
        float u=S(t,12.1f,14);
        float fly=S(t,16.06f,18.42f);
        float phase=3.94f*(t-10.3f);
        V around=a.tool.TransformPoint(.17f+.165f*Cos(phase),.109f+.16f*Sin(phase),.218f+.082f*Sin(phase*2));
        V tip=a.Palm(false)+Y*.078f+a.root.forward*.035f;
        V p=V.Lerp(around,tip,u)+Y*(.197f*Arc(u))+a.root.forward*(.224f*Arc(u));
        p+=fly*(Y*1.08f-a.root.right*.61f+a.root.forward*.44f);
        moth.SetPositionAndRotation(p,a.root.rotation*Quaternion.Euler(16,phase*21+86*fly,10*Cos(phase)));
        moth.localScale=V.one*amount;
        float flap=34+(31-22*u*(1-fly))*Sin(seconds*36);
        wingR.localRotation=Quaternion.Euler(0,0,flap);
        wingL.localRotation=Quaternion.Euler(0,180,flap);
    }
    void MarketLight(){
        var a=folk[7];
        Show(eveningLamp,period==2&&a.working);
        if(period!=2||!a.working)return;
        eveningLamp.SetPositionAndRotation(a.Palm()+a.root.forward*.047f,
            a.root.rotation*Quaternion.Euler(a.pace*8*Sin(seconds*6),0,0));
    }
    void StreetStories(){
        if(!luckyPenny)return;
        TradeProps();Penny();Reading();MarketLight();Visitor();
    }
}
