using UnityEngine;

namespace BornToDig.CharacterMVP
{
    [DefaultExecutionOrder(-200)]
    [DisallowMultipleComponent]
    public sealed class DwarfVisualSlot : MonoBehaviour
    {
        [Header("Drop the finished dwarf Prefab or FBX here later")]
        [SerializeField] private GameObject dwarfVisualPrefab;
        [SerializeField] private Transform modelRoot;

        [Header("Visual alignment")]
        [SerializeField] private Vector3 localPosition = Vector3.zero;
        [SerializeField] private Vector3 localEulerAngles = Vector3.zero;
        [SerializeField] private Vector3 localScale = Vector3.one;

        [Header("Built-in dwarf (empty prefab slot)")]
        [SerializeField] private bool startInThirdPerson = false;
        [SerializeField, Min(1.2f)] private float thirdPersonDistance = 4.1f;
        private DwarfPerspective perspective;
        internal bool ThirdPerson => perspective != null && perspective.ThirdPerson;
        private GameObject spawnedVisual;

        // Opt in per scene. The original controller timing stays in use elsewhere.
        public bool UseClipCadence { get; set; }
        public event System.Action FootPlanted;

        private void Update() => perspective?.BeforeGameplay();
        private void LateUpdate()
        {
            if (perspective == null) return;
            perspective.Present(thirdPersonDistance, UseClipCadence);
            if (perspective.FootPlanted) FootPlanted?.Invoke();
        }
        private void OnDisable() => perspective?.Suspend();
        private void OnDestroy() => perspective?.Dispose();

        public void EquipThirdPersonTool(GameObject prefab) => perspective?.Equip(prefab);

        private void Start()
        {
            RebuildVisual();
        }

        public void ConfigureGeneratedReferences(Transform root, GameObject visualPrefab)
        {
            modelRoot = root;
            dwarfVisualPrefab = visualPrefab;
        }

        public void RebuildVisual()
        {
            perspective?.Dispose();
            perspective = null;
            if (spawnedVisual != null)
            {
                Destroy(spawnedVisual);
                spawnedVisual = null;
            }

            if (modelRoot == null) return;
            var owner = GetComponent<FpsCharacterController>();
            if (!dwarfVisualPrefab && owner && Application.isPlaying)
            {
                var model = Resources.Load<GameObject>(DwarfPerspective.ModelPath);
                if (!model) { Debug.LogError("Dwarf.fbx not found. Keeping FPS.", this); return; }
                spawnedVisual = Instantiate(model, modelRoot, false);
                spawnedVisual.transform.localPosition = localPosition;
                perspective = new DwarfPerspective(owner, spawnedVisual, startInThirdPerson);
                return;
            }
            if (!dwarfVisualPrefab)
            {
                return;
            }

            spawnedVisual = Instantiate(dwarfVisualPrefab, modelRoot);
            spawnedVisual.name = dwarfVisualPrefab.name + "_Visual";
            spawnedVisual.transform.localPosition = localPosition;
            spawnedVisual.transform.localRotation = Quaternion.Euler(localEulerAngles);
            spawnedVisual.transform.localScale = localScale;
        }

        private void OnValidate()
        {
            localScale.x = Mathf.Approximately(localScale.x, 0f) ? 1f : localScale.x;
            localScale.y = Mathf.Approximately(localScale.y, 0f) ? 1f : localScale.y;
            localScale.z = Mathf.Approximately(localScale.z, 0f) ? 1f : localScale.z;
        }
    }
}
