using UnityEngine;
using Period = CinderVillageTime.Period;

[System.Serializable]
public sealed class CinderVillageMusic
{
    public AudioClip morning, noon, evening, night;
    [Range(0, 1)] public float volume = .8f;

    AudioSource current, incoming;

    AudioClip Track(Period period) => period switch
    {
        Period.Morning => morning,
        Period.Noon => noon,
        Period.Evening => evening,
        _ => night
    };

    static AudioSource Channel(GameObject owner)
    {
        var source = owner.AddComponent<AudioSource>();
        source.playOnAwake = false;
        source.loop = true;
        source.spatialBlend = 0;
        source.dopplerLevel = 0;
        source.priority = 32;
        return source;
    }

    public void Begin(GameObject owner, Period period)
    {
        if (!current) current = Channel(owner);
        current.clip = Track(period);
        current.volume = volume;
        if (current.clip) current.Play();
    }

    public void StartRest(Period next)
    {
        var clip = Track(next);
        if (!clip || !current)
        {
            if (incoming) incoming.clip = null;
            return;
        }
        if (!incoming) incoming = Channel(current.gameObject);
        incoming.clip = clip;
        incoming.volume = 0;
        incoming.Play();
    }

    // Follow the village clock so the fade and the lighting finish together.
    public void Blend(float progress)
    {
        if (!incoming || !incoming.clip) return;
        if (progress < 1)
        {
            float angle = progress * Mathf.PI * .5f;
            current.volume = volume * Mathf.Cos(angle);
            incoming.volume = volume * Mathf.Sin(angle);
            return;
        }
        current.Stop();
        incoming.volume = volume;
        (current, incoming) = (incoming, current);
    }

    public void Stop()
    {
        if (current) current.Stop();
        if (incoming) incoming.Stop();
    }
}
