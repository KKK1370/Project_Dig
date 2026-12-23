using UnityEditor;

namespace BornToDig.CharacterMVP.Editor
{
    internal sealed class DwarfModelImporter : AssetPostprocessor
    {
        // The painted body parts use PaintUV_Individual, the second FBX UV set.
        private void OnPostprocessModel(UnityEngine.GameObject root)
        {
            if (assetPath != "Assets/FpsCharacterMVP/Resources/BornToDig/Dwarf.fbx") return;
            foreach (var skin in root.GetComponentsInChildren<UnityEngine.SkinnedMeshRenderer>(true))
            {
                var mesh = skin.sharedMesh;
                if (!mesh || !mesh.HasVertexAttribute(UnityEngine.Rendering.VertexAttribute.TexCoord1)) continue;
                var original = mesh.uv;
                mesh.uv = mesh.uv2;
                mesh.uv2 = original;
            }
        }

        private void OnPreprocessModel()
        {
            const string folder = "Assets/FpsCharacterMVP/Resources/BornToDig/";
            bool body = assetPath == folder + "Dwarf.fbx";
            if (!body && assetPath != folder + "Pickaxe.fbx" && assetPath != folder + "Hammer.fbx") return;
            var model = (ModelImporter)assetImporter;
            model.addCollider = false;
            model.importCameras = false;
            model.importLights = false;
            model.importAnimation = body;
            model.animationType = body ? ModelImporterAnimationType.Generic : ModelImporterAnimationType.None;
            model.optimizeGameObjects = false;
            if (body) model.avatarSetup = ModelImporterAvatarSetup.CreateFromThisModel;
        }
    }
}
