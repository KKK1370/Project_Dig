using UnityEngine;
using static UnityEngine.Mathf;

// Small, offset cycles for neighbours at the stalls and the wash yard.
// The feet remain planted. Only the tunic and its children turn or lean.
public sealed class CinderKeeper : MonoBehaviour
{
    public Transform player,body,head,eyes,left,right;
    public CinderRoutine buyer;
    public enum Chore { Bakery,Water,Greengrocer }
    public Chore task;
    [System.NonSerialized] public CinderVillageTime counterClock;
    [System.NonSerialized] public Transform cover;
    Vector3 leftRest,rightRest;
    float clock,attention,yaw,nextBlink;
    void Awake(){
        leftRest=left.localPosition;rightRest=right.localPosition;
        if(task==Chore.Greengrocer&&TryGetComponent<CinderShift>(out var shift)&&shift.town&&
            shift.town.TryGetComponent<CinderWeather>(out var market))market.grocer=this;
        clock=1.786f+2.28f*(int)task;
        nextBlink=clock+.75f+.87f*(int)task;
    }
    void OnDisable(){
        if(!cover)return;
        cover.gameObject.SetActive(false);
        left.localPosition=leftRest;right.localPosition=rightRest;
    }
    void Update(){
        float dt=Time.deltaTime;
        clock+=dt;
        Vector3 delta=transform.InverseTransformPoint(player.position);
        float angle=Atan2(delta.x,delta.z)*Rad2Deg;
        bool near=Abs(angle)<92 && delta.sqrMagnitude<9;
        attention=MoveTowards(attention,near?1:0,dt*2.13f);
        float t=clock*(task==Chore.Water?.69f:task==Chore.Bakery?.97f:.78f);
        float lift=SmoothStep(0,1,InverseLerp(-.48f,.86f,Sin(t)))*(1-attention);
        float reach=Sin(t*3.5f)*lift;
        float breath=Sin(2.42f*clock);
        float reply=0,buyerAngle=0;
        if(buyer&&buyer.enabled){
            var guest=transform.InverseTransformPoint(buyer.transform.position);
            buyerAngle=Clamp(Atan2(guest.x,guest.z)*Rad2Deg,-40,40);
            reply=buyer.Offer(Time.timeSinceLevelLoad-.46f)*(1-attention);
            lift=Lerp(lift,.83f,reply);
        }
        float bend=task==Chore.Water?22:task==Chore.Greengrocer?12:6;
        body.localRotation=Quaternion.Euler(bend*lift,9*reach,3.3f*lift);
        body.localPosition=Vector3.up*(.224f+.005f*breath-.013f*lift);
        yaw=MoveTowardsAngle(yaw,Lerp(Lerp(26*Sin(.63f*t),buyerAngle,reply),Clamp(angle,-49,49),attention),dt*103);
        head.localRotation=Quaternion.Euler(11*lift-18*attention+1.6f*breath+reply*(5*Cos(t*8)-4),yaw,2*Sin(t));
        if(clock>nextBlink+.153f)nextBlink=clock+3.49f+.931f*Cos(t);
        eyes.localScale=new Vector3(1,1-.972f*Clamp01(1-Abs((clock-nextBlink)/.075f)),1);
        left.localRotation=Quaternion.Euler(-8-47*lift+11*reach-39*reply,9*lift,-13);
        right.localRotation=Quaternion.Euler(-7-56*lift-14*reach,-11*lift,15);
        if(cover&&counterClock)Merchandise();
    }
    // Pick up the striped cover at opening, then fold it over the
    // produce at closing. The neighbouring buyer has time to step back.
    void Merchandise(){
        float h=counterClock.Hour;
        bool morning=h>=5.8f&&h<9.5f,closing=h>=17.2f&&h<20;
        float beat=Repeat(clock,17);
        float amount=(morning||closing)?SmoothStep(0,1,InverseLerp(.2f,1.24f,beat))*
            (1-SmoothStep(0,1,InverseLerp(6.49f,7.65f,beat))):0;
        // Extend the hands first, then unfold vertically between the mittens.
        float unfurl=SmoothStep(0,1,InverseLerp(.52f,1,amount));
        amount=SmoothStep(0,1,InverseLerp(0,.62f,amount));
        if(cover.gameObject.activeSelf!=(unfurl>.01f))cover.gameObject.SetActive(unfurl>.01f);
        var reach=Vector3.forward*(.071f*amount);
        left.localPosition=leftRest+reach;right.localPosition=rightRest+reach;
        if(amount<=.01f)return;
        float swing=SmoothStep(0,1,InverseLerp(1.61f,5.57f,beat));
        if(closing)swing=1-swing;
        float fold=Sin(PI*swing);
        body.localRotation=Quaternion.Slerp(body.localRotation,Quaternion.Euler(2-8*fold,-28+39*swing,0),amount);
        head.localRotation=Quaternion.Slerp(head.localRotation,Quaternion.Euler(10-7*fold,0,0),amount);
        left.localRotation=Quaternion.Slerp(left.localRotation,Quaternion.Euler(-60-fold*8,6,0),amount);
        right.localRotation=Quaternion.Slerp(right.localRotation,Quaternion.Euler(-60-fold*8,-6,0),amount);
        if(unfurl<=.01f)return;
        // The near edge is gripped by both mittens. Keep the hanging
        // edge nearly vertical so the cloth stays on this side of the basket.
        var pos=(left.TransformPoint(0,-.136f,.013f)+right.TransformPoint(0,-.136f,.013f))*.5f;
        // Keep the folded cloth clear of the tunic while the hands come up.
        float forward=Vector3.Dot(pos-body.position,body.forward);
        pos+=body.forward*Max(.076f,.284f-forward)-body.up*.024f;
        cover.SetPositionAndRotation(pos,body.rotation*Quaternion.Euler(-14+12*fold,0,0));
        cover.localScale=new Vector3(1.03f,.9f*unfurl,unfurl);
    }
}
