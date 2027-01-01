using UnityEngine;
using static UnityEngine.Mathf;

// A small pose rig for residents with a fixed place in the street.
public sealed class CinderRoutine : MonoBehaviour {
    public enum Duty { Story, Listen, Bread, Fruit, Forge, Rest, Lunch, Notice, Weigh, Lift }
    public Duty duty;
    public Transform body,head,eyes,left,right,player,tool;
    public ParticleSystem sparks;
    public float offset;
    float gaze,look,previous;
    public const float Impact=.58f;
    public static float StrokeTime(float seconds){
        // Two taps, then time to examine the piece.
        float t=Repeat(seconds,3.94f);
        return t<1.02f?t:Min(1,t-1.02f);
    }
    void Update(){
        float t=Time.timeSinceLevelLoad;
        var d=transform.InverseTransformPoint(player.position);
        float yaw=Atan2(d.x,d.z)*Rad2Deg;
        bool greet=d.sqrMagnitude<6.1f&&Abs(yaw)<80 && duty!=Duty.Forge;
        gaze=MoveTowards(gaze,greet?1:0,Time.deltaTime*3.2f);
        look=MoveTowardsAngle(look,Clamp(yaw,-46,46),Time.deltaTime*106);
        Pose(t);
        if(sparks){
            var stroke=StrokeTime(t);
            if(previous<Impact&&stroke>=Impact&&stroke<.84f)sparks.Emit(14);
            previous=stroke;
        }
    }
    static float Pulse(float a,float b,float c,float d,float t){
        return SmoothStep(0,1,InverseLerp(a,b,t))*SmoothStep(1,0,InverseLerp(c,d,t));
    }
    public float Offer(float seconds)=>Pulse(1,2.13f,3.45f,4.31f,Repeat(seconds+offset,7.2f));
    public void Pose(float seconds){
        float t=seconds+offset;
        float breath=Sin(2.37f*t), sway=Sin(1.13f*t);
        float nod=2*breath,turn=7*sway,dip=0,twist=3*sway,l=-9+3*breath,r=-11-2*breath,spread=12;
        float chat=Repeat(seconds,9.7f);
        switch(duty){
            case Duty.Story:
            case Duty.Listen:
                bool first=duty==Duty.Story;
                float talk=first?Pulse(.24f,1.1f,3.89f,4.54f,chat):Pulse(4.85f,5.54f,7.81f,8.64f,chat);
                float assent=first?Pulse(5.1f,5.83f,6.84f,7.15f,chat):Pulse(1.32f,2.15f,3.31f,3.88f,chat);
                nod+=assent*(5-7*Cos(t*9))+3*talk*Sin(t*6);
                twist+=talk*Sin(3.52f*t)*10;
                r-=talk*(54+19*Sin(t*4.1f)); l-=talk*(31-14*Cos(t*3.1f)); spread+=talk*17;
                break;
            case Duty.Bread:
            case Duty.Fruit:
                float reach=Offer(seconds);
                dip=13*reach; nod+=11*reach-5; turn=11-23*reach;
                twist=9-18*reach; r-=reach*84;
                l-=Pulse(4.11f,4.85f,5.78f,6.32f,Repeat(t,7.2f))*46;
                break;
            case Duty.Forge:
                float f=StrokeTime(seconds);
                float raise=Pulse(.03f,.396f,.41f,Impact,f);
                float recoil=Pulse(Impact,.662f,.687f,.91f,f);
                float rest=Pulse(2.07f,2.56f,3.14f,3.91f,Repeat(seconds,3.94f));
                float a=raise+.148f*recoil+.29f*rest;
                r=-56-54*a;
                l=-41+22*a;
                dip=6-13*a; nod=17+7*a; turn=12+13*rest; twist=0; spread=6+36*a;
                // Carry the weight outboard of the hat; let the hammer face
                // come square to the stock, with no side motion on contact.
                tool.localRotation=Quaternion.AngleAxis(-34*a,Vector3.forward)*Quaternion.Euler(-6-84*a,0,0);
                break;
            case Duty.Rest:
            case Duty.Lunch:
                dip=-6+sway*3;turn=23*Sin(.61f*t);
                l=-43;r=-36;
                if(duty==Duty.Lunch){
                    float bite=Pulse(.55f,1.36f,2.05f,3.22f,Repeat(t,6.85f));
                    r-=bite*76;nod+=bite*18;turn+=bite*14;
                }
                break;
            case Duty.Notice:
                turn=19*Sin(t*.96f);nod=-19+5*sway;
                r-=Pulse(2.1f,3.16f,4.77f,5.58f,Repeat(t,8.3f))*82;
                break;
            case Duty.Weigh:
                dip=6+7*sway;nod=13;turn=17*sway;twist=12*sway;l=-63-9*breath;r=-56+17*breath;
                break;
            case Duty.Lift:
                float high=CinderHoist.Height(seconds);
                nod=-12-29*high;turn=4*sway; r-=high*64;twist=4*sway;
                break;
        }
        float blink=Repeat(t+.25f*Sin(t*.78f),3.95f+.17f*Sin(offset));
        eyes.localScale=new Vector3(1,1-.97f*Clamp01(1-Abs(blink-.12f)/.075f),1);
        body.localPosition=Vector3.up*(.224f+(duty==Duty.Forge?0:.004f*breath));
        body.localRotation=Quaternion.Euler(dip,twist,0);
        head.localRotation=Quaternion.Euler(Lerp(nod,-19-dip,gaze),Lerp(turn,look-twist,gaze),1.9f*sway);
        left.localRotation=Quaternion.Euler(l,0,-spread);
        right.localRotation=Quaternion.Euler(r,0,spread);
        if(tool && duty==Duty.Forge)tool.localPosition=transform.InverseTransformPoint(right.TransformPoint(new Vector3(0,-.136f,.013f)));
    }
}
