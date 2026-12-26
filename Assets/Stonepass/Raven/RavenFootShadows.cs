using UnityEngine;

// The cave shaders project soft boot shadows only onto nearby, upward-facing surfaces.
[DefaultExecutionOrder(600)]
public sealed class RavenFootShadows : MonoBehaviour
{
    [SerializeField] Transform player;
    Transform left, right;
    static readonly int LeftId = Shader.PropertyToID("_RavenLeftSole");
    static readonly int RightId = Shader.PropertyToID("_RavenRightSole");

    public void Bind(Transform target) => player = target;
    void Start() => FindBoots();

    void FindBoots()
    {
        if (!player) return;
        foreach (Transform t in player.GetComponentsInChildren<Transform>(true))
        {
            if (t.name == "Foot.L") left = t;
            if (t.name == "Foot.R") right = t;
        }
    }

    void LateUpdate()
    {
        if (!player) return;
        if ((!left || !right) && Time.frameCount % 120 == 0) FindBoots();
        UpdateShadow(LeftId, left, -1);
        UpdateShadow(RightId, right, 1);
    }

    void UpdateShadow(int id, Transform foot, float side)
    {
        var anchor = player.position + player.right * (.15f * side);
        if (foot && foot.gameObject.activeInHierarchy && (foot.position-player.position).sqrMagnitude < 1.6f)
        {
            anchor = foot.position + player.forward * .048f;
            anchor.y = Mathf.Max(player.position.y, anchor.y - .108f);
        }
        Shader.SetGlobalVector(id,new Vector4(anchor.x,anchor.y,anchor.z,1));
    }

    void OnDisable()
    {
        Shader.SetGlobalVector(LeftId, Vector4.zero);
        Shader.SetGlobalVector(RightId, Vector4.zero);
    }
}
