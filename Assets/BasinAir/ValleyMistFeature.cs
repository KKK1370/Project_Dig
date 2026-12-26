using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Experimental.Rendering;

public sealed class ValleyMistFeature : ScriptableRendererFeature
{
    public Material mist;
    MistPass pass;

    public override void Create()
    {
        pass = new MistPass {renderPassEvent = RenderPassEvent.BeforeRenderingTransparents};
        pass.ConfigureInput(ScriptableRenderPassInput.Depth);
    }
    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData data)
    {
        if (!mist || data.cameraData.cameraType != CameraType.Game ||
            data.cameraData.renderType != CameraRenderType.Base) return;
        pass.material = mist;
        renderer.EnqueuePass(pass);
    }

    sealed class MistPass : ScriptableRenderPass
    {
        public Material material;
        sealed class PassData
        {
            public Material mat;
            public TextureHandle source;
        }
        static readonly Vector4 UV = new Vector4(1, 1, 0, 0);

        public override void RecordRenderGraph(RenderGraph graph, ContextContainer frame)
        {
            var res = frame.Get<UniversalResourceData>();
            if (!res.cameraDepthTexture.IsValid()) return;
            var desc = frame.Get<UniversalCameraData>().cameraTargetDescriptor;
            desc.width = (desc.width + 1) / 2;
            desc.height = (desc.height + 1) / 2;
            desc.depthStencilFormat = GraphicsFormat.None;
            desc.graphicsFormat = GraphicsFormat.R16G16B16A16_SFloat;
            desc.msaaSamples = 1;
            desc.bindMS = false;
            var field = UniversalRenderer.CreateRenderGraphTexture(graph, desc, "Valley scattering", false);
            using (var b = graph.AddRasterRenderPass<PassData>("Valley mist and sun shafts", out var d))
            {
                d.mat = material;
                b.UseTexture(res.cameraDepthTexture);
                if (res.mainShadowsTexture.IsValid()) b.UseTexture(res.mainShadowsTexture);
                b.SetRenderAttachment(field, 0, AccessFlags.Write);
                b.SetRenderFunc(static (PassData p, RasterGraphContext c) =>
                    Blitter.BlitTexture(c.cmd, UV, p.mat, 0));
            }
            using (var b = graph.AddRasterRenderPass<PassData>("Valley mist depth resolve", out var d))
            {
                d.mat = material;
                d.source = field;
                b.UseTexture(field);
                b.UseTexture(res.cameraDepthTexture);
                b.SetRenderAttachment(res.activeColorTexture, 0, AccessFlags.ReadWrite);
                b.SetRenderFunc(static (PassData p, RasterGraphContext c) =>
                    Blitter.BlitTexture(c.cmd, p.source, UV, p.mat, 1));
            }
        }
    }
}
