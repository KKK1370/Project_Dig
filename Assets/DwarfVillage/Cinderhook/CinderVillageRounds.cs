using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    // At work the two short lanes are a matched pair, one on each side
    // of the freight. Lower the box at either end before letting go.
    static float LiftBox(float t)=>Pulse(t,.43f,1.15f,6.95f,7.67f)+Pulse(t,17.19f,18,25,25.78f);
    static void Porters(float t,ref PoseKey k){
        float lift=LiftBox(t);
        float bend=Pulse(t,.01f,.42f,.52f,1.1f)+Pulse(t,6.75f,7.56f,7.67f,7.94f)
            +Pulse(t,16.7f,17.21f,17.29f,18)+Pulse(t,24.94f,25.75f,25.86f,26.42f);
        float hold=Max(lift,bend);
        k.left=k.right=-17-52*hold+24*bend;
        k.lOut=k.rOut=-14*hold;
        k.reach=.099f*hold;
        k.squat=.092f*bend;k.bow=16*bend;
        k.nod=13+12*bend;k.turn=Sin(t*1.46f)*6+(t<8?1:-1)*12*lift;
        if(t>26.4f){
            float rest=Pulse(t,26.5f,27.55f,29.7f,30.9f);
            k.right-=118*rest;k.rOut+=23*rest;k.lean=-12*rest;
            k.nod=-15*rest+5*Sin(3*t);k.attention=1-rest;
        }
    }
    static void Support(bool tipsy,float escort,ref PoseKey k){
        float dir=tipsy?1:-1;
        k.bow=Lerp(k.bow,tipsy?12:3,escort);
        k.lean=dir*escort*(tipsy?14:6);
        k.nod+=tipsy?17*escort:0;k.turn=dir*30*escort;
        k.left=Lerp(k.left,tipsy?-27:0,escort);
        k.right=Lerp(k.right,tipsy?0:-27,escort);
        k.lOut=Lerp(k.lOut,tipsy?29:78,escort);
        k.rOut=Lerp(k.rOut,tipsy?110:15,escort);
    }
    static void Appraise(bool owner,float t,ref PoseKey k){
        float lift=Pulse(t,.71f,2.34f,8.92f,10.67f);
        float high=Pulse(t,2.63f,3.92f,5.23f,6.28f);
        float look=Pulse(t,1.7f,2.64f,6,6.7f);
        float verdict=Pulse(t,6.4f,6.97f,8.55f,9.32f);
        k.left=k.right=-16;
        if(owner){
            k.left=k.right=-18-60*lift-45*high;
            k.lOut=k.rOut=-41*lift;
            k.reach=.153f*lift+.056f*high;
            k.twist=18*Sin(2*t)*look;
            k.bow=12*lift-21*high;k.nod=8*lift-29*high;
            k.turn=10*Sin(t*2);
        }else{
            k.nod=12*look-21*high+13*Sin(8*t)*verdict;
            k.bow=22*look-14*high;
            k.right-=121*look;k.rOut+=27*look;
            k.left-=96*verdict;k.lOut+=21*verdict;
            k.lean=12*Sin(t*2)*look;
        }
    }
    static float Rasp(float t)=>Sin(5.86f*t)*Pulse(Repeat(t,8),.42f,1,5.27f,6);
    static void Hone(float t,ref PoseKey k){
        float rub=Rasp(t),check=Pulse(Repeat(t,8),5.84f,6.54f,7.23f,8);
        k.left=-62-28*check;k.right=-72-35*rub+45*check;
        k.lOut=-17;k.rOut=-16;k.nod=14+6*rub-18*check;
        k.bow=8-14*check;k.turn=13-29*check;
        k.reach=.159f;
    }
    void Polish(ref PoseKey k){
        float rub=Rasp(seconds),check=Pulse(Repeat(seconds,8),5.78f,6.58f,7.38f,8);
        k.sleep=0;k.attention=0;
        k.left=-67-48*check;k.right=-74+13*rub+46*check;
        k.reach=.127f+.065f*check;
        k.lOut=-32;k.rOut=-39-17*rub+22*check;
        k.nod=14+6*rub-21*check;k.bow=7-13*check;k.turn=-16;k.lean=5*rub;
    }
    static void Hurry(Neighbour a,ref PoseKey k){
        float startled=Pulse(a.delay,.04f,.52f,1.1f,1.69f);
        k.sleep=S(a.delay,1.52f,1.89f);
        k.nod=k.sleep*33-29*startled;
        k.left=k.right=-9-58*startled;
        k.lOut=k.rOut=84*startled;
        k.bow=-17*startled+16*a.pace;
        k.squat=.045f*Pulse(a.delay,0,.2f,.29f,.51f);
        k.attention=0;
    }
    void Stargaze(Neighbour a,float dt){
        float t=15-a.delay;
        float point=Pulse(t,4,5.48f,8.68f,10.1f);
        float up=Pulse(t,.41f,2.12f,13.38f,14.88f);
        Walk(a,a.lane[0],a.yaw+31*point,dt);
        Pose(a,12,dt,new PoseKey{nod=-39*up,turn=up*22*Sin(t*.75f),bow=-13*up,
            right=-15-128*point,rOut=16*point,left=-11,lean=7*point});
        Show(a.tool,false);
    }
    static void Bargain(bool vendor,float t,ref PoseKey k){
        float price=Pulse(t,2,2.45f,3.12f,3.54f);
        float counter=Pulse(t,3.19f,3.64f,4.44f,4.78f);
        float deal=Pulse(t,4.38f,4.73f,5.06f,5.39f);
        k.left-=(vendor?counter*28:counter*83)+deal*32;
        k.lOut+=33*(vendor?price:counter);
        k.turn=vendor?12*counter:counter*32*Sin(10*t);
        k.bow+=(vendor?price:counter)*14+11*deal;
        k.nod+=-13*counter+13*Sin(t*11)*deal;
    }
    bool FishChase(float time)=>Variant(11,FloorToInt((time+2.6f*Sin(.096f*time))/42))<.51f;
    static float CatJump(float t)=>Arc(Clamp01((t-4.4f)/.58f))+Arc(Clamp01((t-7.29f)/.62f))+Arc(Clamp01((t-11.78f)/.66f));
    static void Tease(float t,ref PoseKey k){
        float low=Pulse(t,1.7f,3.6f,13.6f,15.3f);
        float hop=CatJump(t+.12f);
        k.squat=.083f*low;k.bow=11*low-15*hop;
        k.left=-17-48*hop;k.right=-42-13*low-44*hop;
        k.reach=.076f;k.twist=-24*low+13*Sin(4*t);
        k.nod=13+11*low-19*hop;k.attention=1-low;
    }
    void TradeProps(){
        var a=folk[3];var b=folk[4];
        float t=Repeat(beats[3],40);
        bool freight=period==1&&a.working&&b.working;
        Show(trunk,freight);
        if(freight){
            float lift=LiftBox(t);
            var p=(a.root.position+b.root.position)*.5f;
            p.y=Max(a.root.position.y,b.root.position.y)+.171f+lift*(.136f+.008f*Abs(Sin(a.phase)));
            trunk.position=p;
        }
        var jeweller=folk[2];
        bool buff=period==3&&!jeweller.working&&jeweller.travel>=jeweller.stairs[^1]-.001f;
        float moment=Repeat(beats[5],RoundTime(1));
        float scale=buff?.74f:period==1&&folk[5].working&&folk[6].working?Pulse(moment,.71f,1.51f,9.7f,10.58f):0;
        Show(specimen,scale>.003f);
        if(scale>.003f){
            var p=buff?jeweller:folk[5];
            var hand=buff?p.Palm(false)+p.root.right*.05f:(p.Palm()+p.Palm(false))*.5f;
            specimen.SetPositionAndRotation(hand+p.root.forward*.07f+Y*.04f,p.root.rotation*Quaternion.Euler(0,seconds*66,9*Sin(seconds*2)));
            specimen.localScale=V.one*scale;
            InFront(p,specimen,buff?.36f:.393f);
        }
        var smith=folk[13];
        bool work=period==1&&smith.working;
        Show(pick,work);Show(stone,work||buff);
        if(work){
            float time=beats[13];
            var q=smith.root.rotation*Quaternion.Euler(11,0,5+5*Sin(time*.81f));
            pick.SetPositionAndRotation(smith.Palm(false)+q*V.right*.157f+smith.root.forward*.03f,q);
            InFront(smith,pick,.318f);
            var contact=pick.TransformPoint(.188f,Rasp(time)*.11f,-.058f);
            float check=Pulse(Repeat(time,8),5.84f,6.54f,7.23f,8);
            stone.SetPositionAndRotation(V.Lerp(contact,smith.Palm()+smith.root.forward*.06f,check),q);
        }else if(buff){
            float check=Pulse(Repeat(seconds,8),5.78f,6.58f,7.38f,8);
            V spot=specimen.position+jeweller.root.right*(.09f+Rasp(seconds)*.021f)+Y*.068f;
            stone.SetPositionAndRotation(V.Lerp(spot,jeweller.Palm()+jeweller.root.forward*.072f,check),jeweller.root.rotation*Quaternion.Euler(13,0,-41));
        }
    }
}
