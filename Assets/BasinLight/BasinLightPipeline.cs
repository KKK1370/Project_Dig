using UnityEngine;
using UnityEngine.Rendering;

// Only the grading preview needs the renderer with stronger contact shadows.
[DisallowMultipleComponent, DefaultExecutionOrder(-950)]
public sealed class BasinLightPipeline : MonoBehaviour
{
    [SerializeField] private RenderPipelineAsset preview;
    private RenderPipelineAsset previous;
    private int level;
    private bool applied;

    public void Configure(RenderPipelineAsset asset) => preview = asset;
    private void OnEnable()
    {
        if (!Application.isPlaying || !preview || applied) return;
        level = QualitySettings.GetQualityLevel();
        previous = QualitySettings.renderPipeline;
        QualitySettings.renderPipeline = preview;
        applied = true;
    }
    private void OnDisable()
    {
        if (!applied) return;
        if (QualitySettings.GetQualityLevel() == level && QualitySettings.renderPipeline == preview)
            QualitySettings.renderPipeline = previous;
        applied = false;
    }
}
