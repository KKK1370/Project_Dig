using System.Collections.Generic;
using UnityEngine;

// Apply only to the dwarf spawned in this scene. BasinFaceLight owns head and eyelids.
[DefaultExecutionOrder(110)]
public sealed class AureoleCostume : MonoBehaviour
{
    [System.Serializable]
    public struct Swap
    {
        public Material source;
        public Material painted;
    }

    [SerializeField] private Swap[] palette;
    private readonly List<(SkinnedMeshRenderer skin, Swap pair)> applied = new();

    public void Configure(Swap[] changes) => palette = changes;

    private void LateUpdate()
    {
        // The model is created at runtime and can be rebuilt by DwarfVisualSlot.
        if (applied.Count > 0 && applied[0].skin) return;
        applied.Clear();
        if (palette == null) return;
        foreach (var renderer in GetComponentsInChildren<SkinnedMeshRenderer>(true))
        {
            foreach (var pair in palette)
            {
                if (!pair.source || !pair.painted || renderer.sharedMaterial != pair.source) continue;
                renderer.sharedMaterial = pair.painted;
                applied.Add((renderer, pair));
                break;
            }
        }
    }

    private void OnDisable()
    {
        foreach (var (skin, pair) in applied)
            if (skin && skin.sharedMaterial == pair.painted) skin.sharedMaterial = pair.source;
        applied.Clear();
    }
}
