using UnityEngine;
using BornToDig.CharacterMVP;

// Local effects for the wooden traverse scene. Distances and timers are in metres and seconds.
[DefaultExecutionOrder(120)]
public sealed class TraverseAir : MonoBehaviour
{
    public CharacterController player;
    public PickaxeViewModel axe;
    public Transform fallingStone;
    public Transform stepDust;
    public MeshCollider floor;
    public MeshRenderer westLake;
    public Transform spring;
    private Vector3 prior, landing;
    private float step, nextFall, startFall;
    private float impactAt = float.PositiveInfinity;
    private bool falling, alternate, touching;
    private Vector4 previousRing;
    private float nextRing;
    private readonly int pulse = Shader.PropertyToID("_TraversePulse");
    private readonly int ringA = Shader.PropertyToID("_TraverseRippleA");
    private readonly int ringB = Shader.PropertyToID("_TraverseRippleB");
    private readonly int dust = Shader.PropertyToID("_TraverseDust");

    private void OnEnable()
    {
        previousRing = new Vector4(0,0,0,-50);
        Shader.SetGlobalVector(pulse,previousRing);
        Shader.SetGlobalVector(ringA,previousRing);
        Shader.SetGlobalVector(ringB,previousRing);
        Shader.SetGlobalVector(dust,previousRing);
        nextFall=Time.time+7.6f;
        prior=player.transform.position;
        fallingStone.gameObject.SetActive(false);
    }

    private void LateUpdate()
    {
        float now=Time.time;
        Vector3 position=player.transform.position, local=position-transform.position;
        var move=Vector3.ProjectOnPlane(position-prior,Vector3.up);
        prior=position;
        float distance=move.magnitude;
        bool moving=distance>.0005f && distance<1.0f;
        float edge=(local.x-10.76f-.71f*Mathf.Sin(.62f*local.z));
        bool east= edge*edge/29.8f+(local.z+59)*(local.z+59)/115f<1.19f;
        bool west=westLake.bounds.SqrDistance(position)<1.84f && local.x< -46;
        float level=east?2.287f:westLake.bounds.center.y;
        bool wet=(east||west)&&local.y<level+.32f;
        if(wet&&(!touching||moving&&now>nextRing))
        {
            Shader.SetGlobalVector(ringB,previousRing);
            previousRing=new Vector4(local.x,level,local.z,now);
            Shader.SetGlobalVector(ringA,previousRing);
            nextRing=now+.39f;
        }
        touching=wet;
        if(player.isGrounded && moving && !wet)
        {
            step+=distance;
            if(step>.94f)
            {
                step=0;alternate=!alternate;
                if(floor.Raycast(new Ray(position+Vector3.up*.36f,Vector3.down),out RaycastHit hit,.52f))
                {
                    var foot=hit.point+Vector3.up*.064f+player.transform.right*(alternate?.143f:-.143f);
                    stepDust.position=foot;
                    Shader.SetGlobalVector(dust,new Vector4(0,0,0,now));
                }
            }
        }
        // The shared player reaches contact after 0.11 s of lift and 0.09 s of downswing.
        if (axe && axe.SwingFrame == Time.frameCount) impactAt = Time.unscaledTime + .20f;
        if (Time.unscaledTime >= impactAt)
        {
            impactAt = float.PositiveInfinity;
            if (axe && axe.IsSwinging)
            {
                var impact = local + player.transform.forward * 1.22f + Vector3.up * 1.08f;
                Shader.SetGlobalVector(pulse, new Vector4(impact.x, impact.y, impact.z, now));
            }
        }
        if(!falling && now>=nextFall)
        {
            nextFall=now+17f+7f*Mathf.PerlinNoise(now,1.37f);
            var probe=position+player.transform.forward*6.8f+player.transform.right*(Mathf.Sin(now)*4.2f);
            if(floor.Raycast(new Ray(probe+Vector3.up*36,Vector3.down),out RaycastHit bottom,55)
                && !Physics.Raycast(bottom.point+Vector3.up*.19f,Vector3.up,14f)
                && bottom.point.y>-.1f && Mathf.Abs(bottom.point.y-position.y)<4f)
            {
                landing=bottom.point+Vector3.up*.052f;
                falling=true;startFall=now;fallingStone.gameObject.SetActive(true);
            }
        }
        if(falling)
        {
            float age=now-startFall;
            float bounce=age-1.62f;
            float h=bounce<0?4.905f*(1.62f*1.62f-age*age):Mathf.Max(0,bounce*(2.26f-4.905f*bounce));
            fallingStone.position=landing+Vector3.up*(h-Mathf.Max(0,bounce-.46f)*.53f)+Vector3.right*Mathf.Clamp(bounce,0,.46f)*.52f;
            fallingStone.Rotate(5*Time.deltaTime*57,0,190*Time.deltaTime);
            if(age>2.57f){falling=false;fallingStone.gameObject.SetActive(false);}
        }
    }
}
