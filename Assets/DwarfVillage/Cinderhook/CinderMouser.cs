using UnityEngine;
using V=UnityEngine.Vector3;
using static UnityEngine.Mathf;

public class CinderMouser:MonoBehaviour {
    public CinderWeather sky;
    public Transform middle,mask,tail,tip,eyes;
    public Transform[] feet;
    public V[] lane;
    public bool napping;
    public float pace=.71f;
    float progress,gait,wait;
    int dir=1;
    float[] lengths;
    public float Travelled{get;private set;}
    void Awake(){
        if(napping)return;
        lengths=new float[lane.Length];
        for(int i=1;i<lane.Length;i++)lengths[i]=lengths[i-1]+V.Distance(lane[i-1],lane[i]);
        progress=.33f*lengths[^1];
        transform.position=At(progress);
    }
    V At(float d){
        int i=1;while(i<lane.Length-1&&d>lengths[i])i++;
        return V.Lerp(lane[i-1],lane[i],InverseLerp(lengths[i-1],lengths[i],d));
    }
    void Update(){
        if(!sky.preview&&!sky.clock.preview)Step(Time.deltaTime,Time.timeSinceLevelLoad);
    }
    public void Step(float dt,float t){
        if(napping){
            middle.localScale=new V(1,1+.031f*Sin(3*t),1);
            tip.localRotation=Quaternion.Euler(0,9*Sin(3*t)*Pow(Max(0,Sin(t*.67f)),3),0);return;
        }
        float end=lengths[^1];
        var d=transform.InverseTransformPoint(sky.clock.player.position);
        bool curious=d.sqrMagnitude<5.6f&&d.z>0;
        bool resting=sky.Air.y>.31f||sky.clock.Night>.81f;
        if(resting)dir=-1;
        var face=(At(progress+.24f)-At(progress-.24f))*dir;
        if(face.sqrMagnitude>.001f)transform.rotation=Quaternion.RotateTowards(transform.rotation,Quaternion.LookRotation(V.ProjectOnPlane(face,V.up)),dt*277);
        wait-=dt;
        float delta=0;
        if(wait<0&&(!curious||resting)&&V.Dot(transform.forward,face.normalized)>.68f){
            float dest=Clamp(progress+dir*pace*dt,0,end);delta=Abs(dest-progress);
            progress=dest;Travelled+=delta;transform.position=At(progress);
            if(progress>=end||progress<=0&&!resting){wait=2.71f;dir=-dir;}
        }
        gait+=delta*14.8f;
        float moving=delta>.0001f?1:0;
        float lift=.012f*Abs(Sin(gait))*moving;
        middle.localPosition=V.up*(.243f+lift+.004f*Sin(t*3));
        mask.localRotation=Quaternion.Euler(curious?-35:4,curious?Clamp(Atan2(d.x,d.z)*Rad2Deg,-66,66):8*Sin(2*t),3*Sin(t));
        eyes.localScale=new V(1,1-.96f*Max(0,1-Abs(Repeat(t,4.81f)-.15f)/.1f),1);
        tail.localRotation=Quaternion.Euler(17+10*Sin(t*2),22*Sin(t*1.75f),0);
        tip.localRotation=Quaternion.Euler(-23+21*Cos(t*2),11,13);
        for(int i=0;i<4;i++){
            float phase=gait+((i==0||i==3)?0:PI);
            feet[i].localRotation=Quaternion.Euler(31*Sin(phase)*moving,0,0);
            feet[i].localPosition=new V(i%2==0?-.073f:.073f,.197f+Max(0,Cos(phase))*.044f*moving,i<2?.138f:-.15f);
        }
    }
}
