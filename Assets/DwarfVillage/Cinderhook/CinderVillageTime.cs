using UnityEngine;
using static UnityEngine.Mathf;

[DefaultExecutionOrder(-450)]
public sealed class CinderVillageTime : MonoBehaviour {
    public enum Period { Morning, Noon, Evening, Night }
    public Period startPeriod=Period.Noon;
    public CinderVillageMusic music=new();
    public Period CurrentPeriod {get;private set;}
    public Period NextPeriod => (Period)(((int)CurrentPeriod+1)%4);
    public static string Label(Period p)=>p switch{
        Period.Morning=>"朝",Period.Noon=>"昼",Period.Evening=>"夕方",_=>"夜"
    };
    static float HourOf(Period p)=>p switch{
        Period.Morning=>6.75f,Period.Noon=>11,Period.Evening=>18, _=>21.5f
    };
    const float RestSeconds=1.5f;
    public bool Resting {get;private set;}
    float elapsed;
    public Light sun;
    public Transform[] shortHands,longHands;
    public AudioSource iron,timbers;
    public CinderRoutine smith;
    public Transform player;
    public Transform[] background;
    public float Hour{get;private set;}
    public float Night{get;private set;}
    public float Evening{get;private set;}
    public float SkipRate{get;private set;}=1;
    public bool preview;
    float lastHit,step;
    Vector3 old;
    static readonly int Sky=Shader.PropertyToID("_CinderTime");
    static float Fade(float a,float b,float h)=>SmoothStep(0,1,InverseLerp(a,b,h));
    void Awake(){
        old=player.position;
        CurrentPeriod=startPeriod;
        Set(HourOf(CurrentPeriod));
    }
    void OnEnable(){
        if(preview)return;
        music.Begin(gameObject,CurrentPeriod);
        if(Resting)music.StartRest(NextPeriod);
    }
    void OnDisable(){
        music.Stop();
        Shader.SetGlobalVector(Sky,Vector4.zero);
    }
    public bool TryRest(){
        if(Resting||preview||Time.timeScale<=0)return false;
        Resting=true;
        elapsed=0;
        music.StartRest(NextPeriod);
        return true;
    }
    void Update(){
        if(preview)return;
        // Advance only during a rest. Midnight lies between night and morning.
        float hour=HourOf(CurrentPeriod);
        if(Resting){
            elapsed+=Time.deltaTime;
            music.Blend(elapsed/RestSeconds);
            if(elapsed>=RestSeconds){
                CurrentPeriod=NextPeriod;
                hour=HourOf(CurrentPeriod);
                Resting=false;
            }else{
                float span=Repeat(HourOf(NextPeriod)-hour,24);
                hour+=span*SmoothStep(0,1,elapsed/RestSeconds);
            }
        }
        SkipRate=Resting?6:1;
        Set(hour);
        float t=Time.timeSinceLevelLoad;
        float hit=CinderRoutine.StrokeTime(t);
        if(smith.enabled&&lastHit<CinderRoutine.Impact&&hit>=CinderRoutine.Impact&&hit<.84f){
            iron.pitch=.953f+.075f*Sin(t*.87f);
            iron.Play();
        }
        lastHit=hit;
        float ds=Vector3.Distance(old,player.position);
        old=player.position;
        if(ds>.0001f&&ds<1.2f){
            step-=ds;
            if(step<0){
                step=.62f;
                if(!timbers.isPlaying&&Physics.Raycast(old+Vector3.up*.18f,Vector3.down,out var floor,.53f)){
                    var n=floor.collider.name;
                    if(n=="Hanging walk"||n=="Ridge crossing"||n=="Old west crossing"||n=="Hammer ford"){
                        timbers.transform.position=floor.point;
                        timbers.pitch=.974f+.123f*Sin(t*2.74f);
                        timbers.Play();step=2.17f+.43f*Sin(t);
                    }
                }
            }
        }
    }
    public void Set(float hours){
        Hour=Repeat(hours,24);
        float day=Fade(4.83f,7.98f,Hour)*(1-Fade(17.22f,20.12f,Hour));
        Night=1-day;
        Evening=Max(Fade(15.3f,17.84f,Hour)*(1-Fade(18.07f,19.96f,Hour)),
            .77f*Fade(4.99f,6.28f,Hour)*(1-Fade(6.33f,8.51f,Hour)));
        Shader.SetGlobalVector(Sky,new Vector4(Night,Evening,Hour,1));
        float altitude=Max(12,52*Sin((Hour-5.98f)*PI/13));
        sun.transform.rotation=Quaternion.Euler(Lerp(altitude,46,Night*Night),Lerp(143+5.7f*(Hour-11),138,Night*Night),0);
        var lamp=Color.Lerp(new Color(1,.885f,.70f),new Color(1,.591f,.314f),Evening);
        sun.color=Color.Lerp(lamp,new Color(.44f,.634f,1),Night*Night);
        sun.intensity=Lerp(1.87f,.48f,Night)*(1-.21f*Evening);
        RenderSettings.ambientSkyColor=Color.Lerp(new Color(.672f,.815f,.927f),new Color(.287f,.395f,.623f),Night);
        RenderSettings.ambientEquatorColor=Color.Lerp(new Color(.58f,.654f,.69f),new Color(.238f,.238f,.332f),Night);
        RenderSettings.ambientGroundColor=Color.Lerp(new Color(.57f,.44f,.29f),new Color(.225f,.136f,.104f),Night);
        RenderSettings.fogColor=Color.Lerp(Color.Lerp(new Color(.471f,.595f,.612f),new Color(.737f,.427f,.289f),Evening),new Color(.078f,.116f,.212f),Night);
        foreach(var hand in shortHands)hand.localRotation=Quaternion.Euler(0,0,-30*Hour);
        foreach(var hand in longHands)hand.localRotation=Quaternion.Euler(0,0,-360*Repeat(Hour,1));
        for(int i=0;i<background.Length;i++){
            var actor=background[i];
            float cycle=Time.timeSinceLevelLoad/(6.6f+i*.72f)+i*1.147f;
            float walk=PingPong(cycle,1);
            float x=.84f*SmoothStep(-1,1,walk);
            actor.localPosition=new Vector3(x,.044f+.039f*Abs(Sin(x*11)),0);
            actor.localRotation=Quaternion.Euler(0,Repeat(cycle,2)<1?76:-76,3*Sin(x*11));
            bool present=Hour>6.4f+i*.19f&&Hour<20.58f+i*.25f;
            if(actor.gameObject.activeSelf!=present)actor.gameObject.SetActive(present);
        }
    }
}
