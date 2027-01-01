using UnityEngine;

// A resident owns their identity and wardrobe. Jobs own their props, work
// surfaces, routes and home poses. Only the assignment changes at dawn.
public sealed partial class CinderCompany {
    sealed class Resident {
        public int id;
        public string name;
        public Mesh[] clothes;
        public Temper temper;
        public int tried, last=-1;
        public float speed, patience, sociability, cooldown;
    }
    sealed class Post {
        public Transform root;
        public MeshFilter[] parts;
        public Resident occupant;
        public void Assign(Resident villager){
            occupant=villager;
            root.name=villager.name;
            for(int i=0;i<parts.Length;i++)parts[i].sharedMesh=villager.clothes[i];
        }
    }

    Post[] posts;
    int[] routeOrder;
    int rounds;
    bool[] waiting;
    float recheck;
    Camera audience;
    public int ResidentAt(int slot)=>posts==null?slot:posts[slot].occupant.id;

    CinderShift hearthGuest;
    void BindPosts(){
        // House 31 has a clear passage between the workbench and the hearth.
        foreach(var actor in locals){
            if(actor.TryGetComponent<CinderWalker>(out var walker)&&walker.trail!=null){
                walker.company=this;
                foreach(var point in walker.trail)if(point.y>9){
                    walker.skyClock=town;break;
                }
            }
            if(actor.TryGetComponent<CinderKeeper>(out var clerk)&&clerk.task==CinderKeeper.Chore.Greengrocer){
                clerk.counterClock=town;
                clerk.cover=CopyProp(folk[8].tool,"Market cover");
            }
            if(!actor.TryGetComponent<CinderShift>(out var shift))continue;
            shift.company=this;
            if(shift.number==34&&shift.gear)shift.gear.localPosition+=Vector3.back*.018f;
            if(shift.number!=31)continue;
            hearthGuest=shift;
            var pos=folk[0].home[^1];
            shift.Hearth(pos+new Vector3(1.02f,0,.09f),fireplaces[0]);
        }
    }
    public bool AtFire=>hearthGuest&&hearthGuest.Home&&period==3&&!folk[0].working&&folk[0].travel>=folk[0].stairs[^1]-.001f;
    public float VillageSeconds=>seconds;
    public float Conversation=>Mathf.Repeat(seconds,18);
    public bool Gathering(int n)=>Variant(28,n)>.34f;

    void FormRoster(){
        if(posts!=null||!Application.isPlaying)return;
        int count=folk.Length+locals.Length;
        var list=new Post[count];
        // Read these only once. In particular, tools parented to a hand do
        // not belong to the costume, and must not be exchanged with it.
        string[] pieces={"Tunic","Portrait","Eyes","Mitten L","Mitten R","Leg L","Leg R","Boot L","Boot R"};
        for(int i=0;i<count;i++){
            Transform actor=i<folk.Length?folk[i].root:locals[i-folk.Length];
            var p=new Post{root=actor,parts=new MeshFilter[pieces.Length]};
            var person=new Resident{id=i,name=actor.name,clothes=new Mesh[pieces.Length]};
            var filters=actor.GetComponentsInChildren<MeshFilter>(true);
            for(int j=0;j<pieces.Length;j++){
                string item=" "+pieces[j];
                foreach(var filter in filters){
                    if(!filter.name.EndsWith(item,System.StringComparison.Ordinal))continue;
                    person.clothes[j]=filter.sharedMesh;p.parts[j]=filter;break;
                }
                if(!p.parts[j]||!person.clothes[j]){
                    Debug.LogWarning("Unknown village rig: "+actor.name+item,this);
                    return;
                }
            }
            // Personality follows the resident when the next morning changes jobs.
            person.temper=(Temper)((i*5+i/6)%6);
            person.speed=.99f+.037f*((i*7)%9)+(person.temper==Temper.Explorer?.16f:person.temper==Temper.Dreamer?-.12f:0);
            person.patience=.83f+.056f*((i*9)%8)+(person.temper==Temper.Dreamer?.36f:0);
            person.sociability=.28f+.065f*((i*3)%7)+(person.temper==Temper.Neighbourly?.31f:0);
            list[i]=p;p.occupant=person;
        }
        posts=list;
        routeOrder=new int[count];waiting=new bool[(count+1)/2];
        var rng=new System.Random(72831);
        for(int i=0;i<count;i++){
            int j=rng.Next(i+1);
            routeOrder[i]=routeOrder[j];routeOrder[j]=i;
        }
        audience=Camera.main;
        BindPosts();
        LoadOutings();
    }

    // Alternating adjacent exchanges on a ring: each resident moves one
    // step in the same direction each day, visiting every post exactly once.
    // Defer a hand-off if the player is looking straight at either actor.
    void NextMorning(){
        if(posts==null)return;
        Exchange(false);
        rounds++;
        for(int i=0;i<waiting.Length;i++)waiting[i]=true;
        Exchange(true);
    }
    void Exchange(bool checkView){
        if(rounds==0)return;
        bool pending=false;
        for(int k=0;k<waiting.Length;k++){
            if(!waiting[k])continue;
            int index=(k*2+((rounds-1)&1))%posts.Length;
            if((posts.Length&1)!=0&&k==waiting.Length-1){waiting[k]=false;continue;}
            var a=posts[routeOrder[index]];
            var b=posts[routeOrder[(index+1)%posts.Length]];
            if(checkView&&(Away(routeOrder[index])||Away(routeOrder[(index+1)%posts.Length])||Visible(a.root)||Visible(b.root))){pending=true;continue;}
            waiting[k]=false;
            var who=a.occupant;
            a.Assign(b.occupant);b.Assign(who);
        }
        recheck=pending?.32f:0;
    }
    bool Visible(Transform actor){
        if(!audience)return false;
        Vector3 pos=actor.position+Vector3.up*.48f;
        if((pos-town.player.position).sqrMagnitude>400)return false;
        var view=audience.WorldToViewportPoint(pos);
        return view.z>0&&view.x>-.14f&&view.x<1.14f&&view.y>-.2f&&view.y<1.2f;
    }
}
