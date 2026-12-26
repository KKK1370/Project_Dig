using UnityEngine;

// Use the authored pivot as the waterline or the centre of the suspended stone.
public sealed class EchoDrift : MonoBehaviour
{
    public bool afloat;
    Vector3 center;
    Quaternion rest;

    void Awake()
    {
        center = transform.localPosition;
        rest = transform.localRotation;
    }

    void Update()
    {
        float t = Time.time;
        if (afloat)
        {
            transform.localPosition = center + Vector3.up * (.029f * Mathf.Sin(t * 1.28f) + .011f * Mathf.Sin(t * 2.06f));
            transform.localRotation = rest * Quaternion.Euler(1.13f * Mathf.Sin(t * 1.48f), 1.6f * Mathf.Sin(t * .45f), .78f * Mathf.Cos(t * 1.25f));
        }
        else
        {
            transform.localPosition = center + Vector3.up * (.129f * Mathf.Sin(t * 1.39f));
            transform.localRotation = rest * Quaternion.AngleAxis(13f * t, Vector3.up);
        }
    }
}
