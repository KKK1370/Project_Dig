using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using BornToDig.CharacterMVP;

// Only the active camera of this diorama receives a macro lens.
[DefaultExecutionOrder(450)]
public sealed class ThimbleFocus : MonoBehaviour
{
    [SerializeField] private FpsCharacterController player;
    [SerializeField] private Renderer ground;
    private MaterialPropertyBlock footprint;
    private static readonly int Feet = Shader.PropertyToID("_ThimbleFeet");
    private Volume volume;
    private DepthOfField lens;

    public void Configure(FpsCharacterController owner, Renderer soil)
    {
        player = owner;
        ground = soil;
    }

    private void Start()
    {
        footprint = new MaterialPropertyBlock();
        volume = GetComponent<Volume>();
        if (volume && volume.profile.TryGet(out lens)) SetFocus();
    }

    private void LateUpdate() => SetFocus();

    public void SetFocus()
    {
        if (!lens || !player || !player.PlayerCamera) return;
        if (ground && footprint != null)
        {
            ground.GetPropertyBlock(footprint);
            footprint.SetVector(Feet, player.transform.position);
            ground.SetPropertyBlock(footprint);
        }
        var cameraTransform = player.PlayerCamera.transform;
        float distance = Vector3.Distance(cameraTransform.position, player.transform.position + Vector3.up * 1.53f);
        // Clear the tool in first person. Ease the effect out as walls push the camera closer.
        float weight = Mathf.SmoothStep(0,1,Mathf.InverseLerp(1.1f,3.8f,distance));
        lens.mode.Override(weight < .015f ? DepthOfFieldMode.Off : DepthOfFieldMode.Bokeh);
        lens.focalLength.Override(Mathf.Lerp(27,68,weight));
        lens.focusDistance.Override(Mathf.Max(1.55f,distance*1.36f));
    }
}
