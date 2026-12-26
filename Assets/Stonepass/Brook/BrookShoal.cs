using UnityEngine;

// The phase offsets keep neighbours in formation while their tails beat independently.
public sealed class BrookShoal : MonoBehaviour
{
    public Vector2 radius;
    public float radiansPerSecond;
    public Vector3[] offsets;
    Transform[] fish;

    public Vector3 Sample(float time, int i)
    {
        Vector3 d = offsets[i];
        float a = time * radiansPerSecond + d.x;
        float phase = a + .105f * Mathf.Sin(a * 2f) + .036f * Mathf.Sin(a * 4f + i);
        float x = (radius.x + d.y) * Mathf.Cos(phase);
        float z = (radius.y + d.y) * Mathf.Sin(phase);
        return new Vector3(x + .12f * Mathf.Sin(phase * 3f), d.z + .043f * Mathf.Sin(time * 1.52f + 2.1f*i), z);
    }

    void Awake()
    {
        fish = new Transform[offsets.Length];
        for (int i = 0; i < fish.Length; i++) fish[i] = transform.GetChild(i);
    }

    void Update()
    {
        float t = Time.time;
        for (int i=0; i<fish.Length; i++)
        {
            Vector3 p = Sample(t, i);
            Vector3 travel = Sample(t + .16f, i) - Sample(t - .16f, i);
            fish[i].localPosition = p;
            fish[i].localRotation = Quaternion.LookRotation(travel, Vector3.up);
        }
    }
}
