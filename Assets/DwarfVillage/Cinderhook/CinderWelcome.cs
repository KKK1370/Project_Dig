using UnityEngine;
using static UnityEngine.Mathf;

[DefaultExecutionOrder(180)]
public sealed class CinderWelcome:MonoBehaviour {
    public CinderVillageTime town;
    public Behaviour duty;
    public Transform sleeve,head;
    public CinderWalker walker;
    public CinderDelivery courier;
    float began=-30,ready;
    bool seen;
    public int Count{get;private set;}
    void LateUpdate(){
        if(!duty.enabled||town.preview||courier&&courier.Carrying)return;
        float t=Time.timeSinceLevelLoad;
        var d=transform.InverseTransformPoint(town.player.position);
        float r=d.sqrMagnitude;
        if(r>21)seen=false;
        if(!seen&&r<7.8f&&d.z>.23f&&t>ready){
            seen=true;began=t;ready=t+12;Count++;
        }
        float a=t-began;
        if(a>=1.43f)return;
        float w=SmoothStep(0,1,Clamp01(Min(a,1.43f-a)*3.3f));
        float look=Clamp(Atan2(d.x,d.z)*Rad2Deg,-51,51);
        head.localRotation=Quaternion.Slerp(head.localRotation,Quaternion.Euler(-19+9*Sin(a*6.02f),look,5),w);
        if(sleeve)sleeve.localRotation=Quaternion.Slerp(sleeve.localRotation,Quaternion.Euler(-29,0,-113+15*Sin(13*a)),w);
    }
}
