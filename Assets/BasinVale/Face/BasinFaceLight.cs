using UnityEngine;
using BornToDig.CharacterMVP;

// Scene-local replacement. The source prefab, textures and lighting stay shared.
[DefaultExecutionOrder(100)]
public sealed class BasinFaceLight : MonoBehaviour
{
    [SerializeField] Material face;
    [SerializeField] FpsCharacterController player;
    SkinnedMeshRenderer head, lids;
    Material previous;
    Material[] eyelids;

    public void Configure(FpsCharacterController owner, Material material)
    {
        player = owner;
        face = material;
    }
    void LateUpdate()
    {
        if (head || !player || !face) return;
        foreach (var skin in player.GetComponentsInChildren<SkinnedMeshRenderer>(true))
        {
            if (skin.name == "Head") head = skin;
            if (skin.name == "Eyelids") lids = skin;
        }
        if (!head) return;
        previous = head.sharedMaterial;
        head.sharedMaterial = face;
        if (lids)
        {
            eyelids = lids.sharedMaterials;
            var slots = lids.sharedMaterials;
            for (int i=0; i<slots.Length; ++i)
                if (slots[i] == previous) slots[i] = face;
            lids.sharedMaterials = slots;
        }
    }
    void OnDisable()
    {
        if (head && head.sharedMaterial == face) head.sharedMaterial = previous;
        if (lids && eyelids != null) lids.sharedMaterials = eyelids;
        head = lids = null;
    }
}
