using UnityEngine;
using static UnityEngine.Mathf;
public sealed class CinderHoist : MonoBehaviour{
    public Transform cage,lead,wheel;
    public float low,high,axle;
    public static float Height(float seconds){
        float t=Repeat(seconds+4,23);
        return SmoothStep(0,1,InverseLerp(3,10,t))-SmoothStep(0,1,InverseLerp(14,21,t));
    }
    public void Sample(float t){
        float y=Lerp(low,high,Height(t));
        cage.localPosition=Vector3.up*y;
        lead.localScale=new Vector3(1,axle-y-1.15f,1);
        wheel.localRotation=Quaternion.Euler((high-y)*Rad2Deg/.308f,0,0);
    }
    void Update()=>Sample(Time.timeSinceLevelLoad);
}
