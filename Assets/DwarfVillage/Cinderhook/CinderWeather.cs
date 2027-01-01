using UnityEngine;
using BornToDig.CharacterMVP;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

[DefaultExecutionOrder(-420)]
public sealed class CinderWeather : MonoBehaviour {
    public CinderVillageTime clock;
    public CinderInteriors interior;
    public AudioSource feet;
    public AudioClip[] steps;
    public byte[] paving;
    public GameObject[] wares,packed;
    // The greengrocer and the fruit buyer stand on opposite sides of this basket.
    const int FruitStand=2;
    [System.NonSerialized] public CinderKeeper grocer;
    public Transform[] birds,leftWing,rightWing;
    public ParticleSystem[] vents;
    public bool preview;
    public Vector4 Air {get;private set;}
    public const int Width=640,Depth=400;
    public static int Cell(V p){
        int x=FloorToInt(p.x*4)+Width/2,z=FloorToInt(p.z*4)+Depth/2;
        return x>=0&&x<Width&&z>=0&&z<Depth?z*Width+x:-1;
    }
    static readonly int Atmos=Shader.PropertyToID("_CinderAir");
    DwarfVisualSlot dwarf;
    public int StepsPlayed=>foot;
    int foot;
    System.Random rng=new System.Random(17704);
    void Awake(){
        dwarf=clock.player.GetComponent<DwarfVisualSlot>();
        // Leave room for both hoods and the folded cloth. Keep the base
        // on the pavement and shrink the basket collider with its mesh.
        if(wares.Length>2*FruitStand)wares[2*FruitStand].transform.localScale*=.82f;
        foreach(var clip in steps)clip.LoadAudioData();
        Apply(clock.Hour,0,true);
    }
    void OnEnable(){
        if(!dwarf)return;
        dwarf.UseClipCadence=true;
        dwarf.FootPlanted+=PlayFootstep;
    }
    void OnDisable(){
        if(dwarf){
            dwarf.FootPlanted-=PlayFootstep;
            dwarf.UseClipCadence=false;
        }
        Shader.SetGlobalVector(Atmos,Vector4.zero);
    }
    static float Ramp(float a,float b,float t)=>SmoothStep(0,1,InverseLerp(a,b,t));
    static float Band(float a,float b,float c,float d,float t)=>Ramp(a,b,t)*(1-Ramp(c,d,t));
    public void Apply(float hour,float dt,bool snap=false){
        float cloudy=Band(11.35f,12.93f,15.09f,16.75f,hour);
        float fog=Max(Band(4.35f,6,6.86f,8.77f,hour),.44f*cloudy);
        var target=new Vector4(cloudy,0,fog,0);
        Air=snap?target:Vector4.MoveTowards(Air,target,dt*1.16f);
        Shader.SetGlobalVector(Atmos,Air);
        // The sun is set from the clock before this pass each frame.
        clock.sun.intensity*=1-.46f*Air.x;
        for(int i=0;i<packed.Length;i++){
            bool open=Trading(i,hour);
            // During the evening time skip, wait for both sides of the counter
            // to clear before swapping in the larger crate and its collider.
            if(i==FruitStand&&!open&&!snap&&grocer&&!packed[i].activeSelf){
                V p=packed[i].transform.position;
                open=(grocer.transform.position-p).sqrMagnitude<1.44f||
                    (grocer.buyer&&(grocer.buyer.transform.position-p).sqrMagnitude<1.44f);
            }
            for(int j=i*2;j<i*2+2;j++)
                if(wares[j].activeSelf!=open)wares[j].SetActive(open);
            if(packed[i].activeSelf==open)packed[i].SetActive(!open);
        }
        for(int i=0;i<vents.Length;i++){
            var emission=vents[i].emission;emission.rateOverTime=2.2f+6*Ramp(.24f,.89f,Sin(Time.time*.55f+i*3.6f));
        }
        Birds(Time.timeSinceLevelLoad,hour);
    }
    static bool Trading(int section,float hour){
        float closed=section switch{0=>19.58f,1=>19.49f,2=>19.34f,_=>18.53f};
        // Both residents start before 06:45. Put away the wide night crate
        // before they arrive, even if the player stays at dawn for hours.
        float opened=section==FruitStand?6.35f:7.46f+.126f*section;
        return hour>=opened&&hour<closed;
    }
    public bool Sheltered(V p){
        for(int i=0;i<interior.homes.Length;i++){
            var b=interior.homes[i];
            if((p-b.threshold.position).sqrMagnitude>310)continue;
            V q=b.room.InverseTransformPoint(p);
            if(q.y<-.55f||q.y>4)continue;
            if(Abs(q.x)<(i==3?6.6f:4.12f)&&Abs(q.z)<(i==3?6.87f:4.05f))return true;
            V a=b.threshold.InverseTransformPoint(p);
            if(Abs(a.x)<1.07f&&a.z>-.27f&&a.z<b.hallLength+.25f)return true;
        }
        return false;
    }
    float Random01()=>(float)rng.NextDouble();
    public void Birds(float t,float h){
        for(int i=0;i<birds.Length;i++){
            var b=birds[i];bool active=h>6&&h<19.4f;
            if(b.gameObject.activeSelf!=active)b.gameObject.SetActive(active);
            if(!active)continue;
            float k=.129f*t-i*.067f+.025f*Sin(.69f*t+i);
            float rx=30+2.1f*Sin(4.4f*i);
            b.position=new V(rx*Sin(k),23.35f+Sin(k*3+i*.72f)*1.44f+.35f*i,6+(21+1.56f*i)*Cos(k));
            b.rotation=Quaternion.LookRotation(new V(rx*Cos(k),3*Cos(k*3+i*.72f),-(21+1.56f*i)*Sin(k)))*Quaternion.Euler(0,0,-18+7*Sin(k*4));
            float flap=9+36*Sin(14.4f*t+i*1.41f)*Ramp(-.16f,.5f,Sin(2*t+i));
            leftWing[i].localRotation=Quaternion.Euler(0,0,-flap);rightWing[i].localRotation=Quaternion.Euler(0,0,flap);
        }
    }
    public int Surface(V p){
        if(Physics.Raycast(p+V.up*.19f,V.down,out var hit,.57f)){
            string s=hit.collider.name;
            if(s=="Hanging walk"||s=="Ridge crossing"||s=="Old west crossing"||s=="Hammer ford")return 2;
            if(s.StartsWith("Room")||hit.collider.GetComponentInParent<CinderInteriors>()!=null)return 3;
        }
        if(Sheltered(p))return 3;
        int j=Cell(p);return j>=0&&paving[j]!=0?0:1;
    }
    void PlayFootstep(){
        if(preview||clock.preview)return;
        int s=Surface(clock.player.position);foot++;
        int i=s switch {0=>foot%3,1=>3+foot%4,2=>7+foot%4,_=>11+foot%2};
        feet.pitch=.94f+.102f*Random01();
        feet.PlayOneShot(steps[i],s==1?.238f:.311f);
    }
    void Update(){
        if(preview||clock.preview)return;
        Apply(clock.Hour,Time.deltaTime);
    }
}
