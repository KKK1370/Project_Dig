using UnityEngine;
using UnityEngine.InputSystem;

namespace BornToDig.CharacterMVP
{
    // Optional per-player lens control. Collision avoidance never changes the selected view.
    [RequireComponent(typeof(FpsCharacterController), typeof(DwarfVisualSlot))]
    [DisallowMultipleComponent]
    public sealed class DwarfFieldOfView : MonoBehaviour
    {
        private const int Minimum = 55, Maximum = 95;
        private const string TpsKey = "BornToDig.Camera.TPS.VerticalFov";
        private const string FpsKey = "BornToDig.Camera.FPS.VerticalFov";
        [SerializeField, Range(Minimum, Maximum)] private int defaultTps = 75;
        [SerializeField, Range(Minimum, Maximum)] private int defaultFps = 80;

        private FpsCharacterController player;
        private DwarfVisualSlot slot;
        private CharacterMvpHud hud;
        private Camera lens;
        private float original, showUntil, saveAt;
        private int tps, fps;
        private bool third, pending;
        private GUIStyle label;
        private int Current => third ? tps : fps;

        private void OnEnable()
        {
            player = GetComponent<FpsCharacterController>();
            slot = GetComponent<DwarfVisualSlot>();
            hud = GetComponent<CharacterMvpHud>();
            tps = Mathf.Clamp(PlayerPrefs.GetInt(TpsKey, defaultTps), Minimum, Maximum);
            fps = Mathf.Clamp(PlayerPrefs.GetInt(FpsKey, defaultFps), Minimum, Maximum);
        }

        private void LateUpdate()
        {
            if (!lens)
            {
                lens = player.PlayerCamera;
                if (!lens) return;
                original = lens.fieldOfView;
            }

            float now = Time.unscaledTime;
            bool selected = slot.ThirdPerson;
            if (third != selected) showUntil = 0;
            third = selected;
            var mouse = Mouse.current;
            if (mouse != null && player.InputCaptured && Time.timeScale > 0f)
            {
                float wheel = mouse.scroll.ReadValue().y;
                bool reset = mouse.middleButton.wasPressedThisFrame;
                if (reset || wheel != 0f)
                {
                    // Windows may report multiples of 120 or normalized wheel ticks.
                    int ticks = Mathf.Abs(wheel) >= 120f ? Mathf.RoundToInt(wheel / 120f) : (int)Mathf.Sign(wheel);
                    int next = reset ? (third ? defaultTps : defaultFps) : Mathf.Clamp(Current - ticks, Minimum, Maximum);
                    if (next != Current)
                    {
                        if (third) tps = next;
                        else fps = next;
                        PlayerPrefs.SetInt(third ? TpsKey : FpsKey, next);
                        pending = true;
                        saveAt = now + .6f;
                    }
                    showUntil = now + 1.8f;
                }
            }

            if (lens.fieldOfView != Current) lens.fieldOfView = Current;
            if (pending && now >= saveAt) Save();
        }

        private void Save()
        {
            if (!pending) return;
            PlayerPrefs.Save();
            pending = false;
        }

        private void OnDisable()
        {
            Save();
            if (lens) lens.fieldOfView = original;
            lens = null;
            showUntil = 0f;
        }

        private void OnGUI()
        {
            if (!lens || Time.timeScale <= 0f || Event.current.type != EventType.Repaint) return;
            bool help = hud && hud.enabled && !hud.HideControlHints;
            float remaining = showUntil - Time.unscaledTime;
            if (!help && remaining <= 0) return;
            if (label == null)
                label = new GUIStyle(GUI.skin.label) { alignment = TextAnchor.MiddleCenter, fontStyle = FontStyle.Bold };
            float scale = Mathf.Min(Screen.width / 376f, Mathf.Clamp(Screen.height / 920f, .8f, 1.4f));
            var old = GUI.matrix;
            var color = GUI.color;
            GUI.matrix = Matrix4x4.TRS(new Vector3(Screen.width * .5f, Screen.height - 105f * scale, 0),
                Quaternion.identity, Vector3.one * scale);
            float alpha = help ? 1f : Mathf.Clamp01(remaining * 4f);
            var gold = new Color(1f, .78f, .33f);
            void Bar(Rect rect, Color tint)
            {
                GUI.color = new Color(tint.r, tint.g, tint.b, tint.a * alpha);
                GUI.DrawTexture(rect, Texture2D.whiteTexture);
            }
            Bar(new Rect(-174, 0, 348, 78), new Color(.033f,.077f,.094f,.91f));
            Bar(new Rect(-150, 36, 300, 4), new Color(.29f,.35f,.38f));
            float length = 300f * Mathf.InverseLerp(Minimum, Maximum, Current);
            Bar(new Rect(-150, 36, length, 4), gold);
            Bar(new Rect(-153 + length, 32, 6, 12), gold);
            GUI.color = new Color(1f, 1f, 1f, alpha);
            label.fontSize = 17;
            label.normal.textColor = gold;
            GUI.Label(new Rect(-165, 3, 330, 28), (third ? "TPS" : "FPS") + "    FOV   " + Current + "°", label);
            label.fontSize = 13;
            label.normal.textColor = new Color(.86f,.92f,.94f);
            GUI.Label(new Rect(-165, 46, 330, 25), "Scroll to adjust     /     Middle click to reset", label);
            GUI.matrix = old;
            GUI.color = color;
        }
    }
}
