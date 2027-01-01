using System;
using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    // Every post has two joins on its commute. The atlas stores sampled
    // walks in centimetres. Decode just the few routes in use, into pools.
    enum Pastime : byte { Stroll, Visit, Shop, Inn, Detour, Square }
    enum Temper : byte { Explorer, Neighbourly, Collector, Merry, Curious, Dreamer }

    struct Outing {
        public Pastime kind;
        public int destination, host, offset, count, stop;
        public float yaw, metres;
    }
    sealed class Junction {
        public int first,last;
        public Outing[] choices;
        public CinderShift shift;
        public Behaviour duty;
        public Transform handProp;
        public bool bench, outingRequested;
        public float next;
        public Trip trip;
    }
    sealed class Trip {
        public int slot=-1, sign, cursor;
        public Outing path;
        public V[] points;
        public float[] distance;
        public V side;
        public float speed, phase, pace, progress, idle, duration, wait, sample, retreat;
        public bool arrived, returning, cutShort;
        public V seat;
        public Quaternion facing;
        public int period;
        public Transform mug,coin;
        public float length=>distance[path.count-1];
    }
    Junction[] leisure;
    Trip[] trips;
    byte[] walks;
    readonly Trip[] taken=new Trip[64];
    float nextDeparture,nextFreeHour;
    System.Random dice;

    int Short(ref int k){k+=2;return (short)(walks[k-2]|walks[k-1]<<8);}
    V Point(ref int k)=>new V(Short(ref k),Short(ref k),Short(ref k))*.01f;
    void LoadOutings(){
        var asset=Resources.Load<TextAsset>("CinderhookPaths");
        if(!asset)return;
        walks=asset.bytes;
        int k=0;
        if(Short(ref k)!=3102||walks[k++]!=posts.Length)return;
        var junctions=new Junction[posts.Length];
        int capacity=0;
        for(int i=0;i<posts.Length;i++){
            var root=posts[i].root;
            var j=junctions[i]=new Junction{first=Short(ref k),last=Short(ref k),
                choices=new Outing[walks[k++]], next=seconds+(i>=folk.Length&&(root.GetComponent<CinderShift>()==null)?4+(i*17)%20:0)};
            if(i>=folk.Length&&!root.TryGetComponent(out j.shift)){
                if(root.TryGetComponent<CinderWalker>(out var w))j.duty=w;
                else if(root.TryGetComponent<CinderRoutine>(out var r)){
                    j.bench=true;j.duty=r;j.handProp=r.right.Find("Rye heel");
                }
            }
            for(int b=0;b<j.choices.Length;b++){
                var o=new Outing{kind=(Pastime)walks[k++],destination=walks[k++],host=walks[k++],
                    yaw=Short(ref k)*.1f,stop=Short(ref k),count=Short(ref k),offset=k};
                capacity=Max(capacity,o.count);
                V prev=Point(ref k);
                for(int z=1;z<o.count;z++){
                    int a=walks[k++];
                    V next=a==255?Point(ref k):prev+new V(a-127,walks[k++]-127,walks[k++]-127)*.01f;
                    o.metres+=V.Distance(prev,next);prev=next;
                }
                j.choices[b]=o;
            }
        }
        leisure=junctions;
        dice=new System.Random(seed^79221);
        trips=new Trip[6];

        for(int i=0;i<trips.Length;i++)trips[i]=new Trip{
            points=new V[capacity],distance=new float[capacity],
            mug=CopyProp(folk[3].tool,"Inn cup"),coin=CopyProp(fare,"Stall coin")};
    }

    void Unpack(Trip t,Outing o){
        t.path=o;
        int k=o.offset;
        V p=t.points[0]=Point(ref k);
        for(int z=1;z<o.count;z++){
            int a=walks[k++];
            V q=a==255?Point(ref k):p+new V(a-127,walks[k++]-127,walks[k++]-127)*.01f;
            t.points[z]=q;
            t.distance[z]=t.distance[z-1]+V.Distance(p,q);
            p=q;
        }
    }
    static V SampleTrip(Trip t,float d){
        int i=t.cursor;
        while(i>0&&d<t.distance[i])i--;
        while(i<t.path.count-2&&d>t.distance[i+1])i++;
        t.cursor=i;
        return V.Lerp(t.points[i],t.points[i+1],InverseLerp(t.distance[i],t.distance[i+1],d));
    }
}
