using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Animations;
using UnityEngine.InputSystem;
using UnityEngine.Playables;

namespace BornToDig.CharacterMVP
{
    // Owns only the third-person presentation. Input, hits and loot stay on the FPS player.
    internal sealed class DwarfPerspective
    {
        internal const string ModelPath = "BornToDig/Dwarf";
        private readonly FpsCharacterController player;
        private readonly CharacterController motor;
        private readonly PickaxeViewModel swing;
        private readonly Transform camera;
        private readonly Vector3 eye;
        private readonly GameObject visual;
        private readonly Transform socket;
        private readonly Dictionary<string, AnimationClipPlayable> poses = new Dictionary<string, AnimationClipPlayable>();
        private readonly RaycastHit[] hits = new RaycastHit[24];
        private PlayableGraph graph;
        private AnimationMixerPlayable mixer;
        private readonly Transform[] upperBody;
        private readonly Quaternion[] swingPose;
        private readonly Transform hips, spine;
        private readonly float hipHeight;
        private bool inFlight;
        private string jumpName;
        private float airTime, jumpWeight, landingWeight, landingTime;
        private GameObject tool;
        private string active;
        private float time;
        private bool thirdPerson;
        internal bool ThirdPerson => thirdPerson;

        private float swingRemaining;
        private bool showingBody;
        private bool cameraMoved;

        internal DwarfPerspective(FpsCharacterController owner, GameObject body, bool startInThirdPerson)
        {
            player = owner;
            motor = owner.GetComponent<CharacterController>();
            swing = owner.GetComponent<PickaxeViewModel>();
            visual = body;
            if (player.PlayerCamera == null || !motor) { Fail("Missing player camera or motor"); return; }
            camera = player.PlayerCamera.transform;
            eye = camera.localPosition;
            Transform right = null, left = null;
            foreach (Transform bone in body.GetComponentsInChildren<Transform>(true))
            {
                if (bone.name == "UpperArm.R") right = bone;
                if (bone.name == "UpperArm.L") left = bone;
                if (bone.name == "Hips") hips = bone;
                if (bone.name == "Spine") spine = bone;
                if (bone.name == "Equipment_R") socket = bone;
            }
            Animator animator = body.GetComponent<Animator>();
            if (!animator) animator = body.AddComponent<Animator>();
            if (!left || !right || !socket || !hips || !spine) { Fail("Missing dwarf bones"); return; }

            Vector3 front = Vector3.Cross(right.position - left.position, player.transform.up);
            body.transform.rotation = Quaternion.FromToRotation(front, player.transform.forward) * body.transform.rotation;
            float shoulderWidth = Vector3.Distance(left.position, right.position);
            if (shoulderWidth > .0001f) body.transform.localScale *= motor.height * .29f / shoulderWidth;
            animator.applyRootMotion = false;
            animator.cullingMode = AnimatorCullingMode.AlwaysAnimate;
            graph = PlayableGraph.Create("BornToDig Dwarf");
            graph.SetTimeUpdateMode(DirectorUpdateMode.Manual);
            hipHeight = Vector3.Dot(hips.position - body.transform.position, player.transform.up);
            var output = AnimationPlayableOutput.Create(graph, "Dwarf", animator);
            mixer = AnimationMixerPlayable.Create(graph, 2);
            output.SetSourcePlayable(mixer);
            foreach (AnimationClip clip in Resources.LoadAll<AnimationClip>(ModelPath))
            {
                if (clip.name.StartsWith("__preview__") || clip.legacy) continue;
                string name = clip.name.Substring(clip.name.LastIndexOf('|') + 1);
                poses[name] = AnimationClipPlayable.Create(graph, clip);
            }
            foreach (string key in new[] { "Idle", "Walk", "Run", "Jump", "JumpWalk", "JumpRun", "Mine" })
                if (!poses.ContainsKey(key)) { Fail("Missing animation: " + key); return; }

            // Override only the spine subtree. The jump still controls hips, knees and feet.
            upperBody = spine.GetComponentsInChildren<Transform>(true);
            swingPose = new Quaternion[upperBody.Length];

            Equip(Resources.Load<GameObject>("BornToDig/Pickaxe"));
            graph.Play();
            thirdPerson = startInThirdPerson;
            visual.SetActive(false);
        }

        private void Fail(string reason)
        {
            Debug.LogError(reason + ". Keeping FPS view.", player);
            if (graph.IsValid()) graph.Destroy();
            visual.SetActive(false);
        }

        internal void Equip(GameObject prefab)
        {
            if (tool) { tool.SetActive(false); Object.Destroy(tool); }
            tool = null;
            if (!prefab || !socket) return;
            tool = Object.Instantiate(prefab, socket, false);
            Transform marker = tool.transform.Find("GripOrigin");
            tool.transform.localRotation = marker ? Quaternion.Inverse(marker.localRotation) : Quaternion.identity;
            tool.transform.localPosition = marker
                ? -(tool.transform.localRotation * Vector3.Scale(marker.localPosition, tool.transform.localScale))
                : Vector3.zero;
            tool.SetActive(false);
        }

        // Restore the original eye before MiningTool, skill and pickup Update calls.
        internal void BeforeGameplay()
        {
            if (cameraMoved && camera) camera.localPosition = eye;
            cameraMoved = false;
            if (graph.IsValid() && player.InputCaptured && Time.timeScale > 0f &&
                Keyboard.current != null && Keyboard.current.vKey.wasPressedThisFrame)
                thirdPerson = !thirdPerson;
        }

        private float stridePhase;
        internal bool FootPlanted { get; private set; }

        // Both dwarf clips plant L at 0 and R at 0.5. Keep a single phase across
        // walk/run and camera changes, including frames where the body is hidden.
        private void AdvanceStride(bool moving, bool running, float speed, float dt)
        {
            if (!moving || !motor.isGrounded)
            {
                stridePhase = 0f;
                return;
            }
            float length = poses[running ? "Run" : "Walk"].GetAnimationClip().length;
            float rate = Mathf.Clamp01(speed / Mathf.Max(.01f, player.WalkSpeed));
            float next = stridePhase + dt * rate / length;
            FootPlanted = next >= (stridePhase < .5f ? .5f : 1f);
            stridePhase = Mathf.Repeat(next, 1f);
        }

        internal void Present(float distance, bool useClipCadence)
        {
            FootPlanted = false;
            if (!graph.IsValid() || !camera) return;
            bool visible = false;
            if (thirdPerson)
            {
                Vector3 origin = camera.parent ? camera.parent.TransformPoint(eye) : eye;
                Vector3 back = -camera.forward;
                int count = Physics.SphereCastNonAlloc(origin, .34f, back, hits, distance,
                    Physics.DefaultRaycastLayers, QueryTriggerInteraction.Ignore);
                for (int i = 0; i < count; i++)
                    if (!hits[i].transform.IsChildOf(player.transform))
                        distance = Mathf.Min(distance, hits[i].distance - .06f);
                if (distance > 1.05f)
                {
                    // Dolly straight back so the rendered crosshair stays on the gameplay ray.
                    camera.position = origin + back * distance;
                    cameraMoved = true;
                    visible = true;
                }
            }
            if (visible != showingBody)
            {
                visual.SetActive(visible);
                if (swing) swing.SetFirstPersonVisible(!visible);
                showingBody = visible;
                active = null;
                inFlight = false;
                jumpWeight = 0f;
            }
            Vector3 velocity = motor.velocity;
            float speed = new Vector2(velocity.x, velocity.z).magnitude;
            bool moving = speed > .1f && player.InputCaptured;
            bool running = moving && speed > player.WalkSpeed * 1.05f;
            if (useClipCadence) AdvanceStride(moving, running, speed, Time.deltaTime);
            if (!visible) { swingRemaining = 0; return; }
            bool swinging = swing && swing.SwingFrame == Time.frameCount;
            if (swinging) swingRemaining = Mathf.Max(.42f, swing.SwingInterval);
            swingRemaining = Mathf.Max(0f, swingRemaining - Time.deltaTime);
            // Contact, not vertical speed, ends a jump. Keep its takeoff pose family
            // even if the player releases a direction or Shift while in the air.
            bool airborne = !motor.isGrounded;
            float dt = Time.deltaTime;
            if (airborne && !inFlight)
            {
                jumpName = running ? "JumpRun" : moving ? "JumpWalk" : "Jump";
                Connect(1, jumpName);
                airTime = 0f;
                landingTime = 0f;
            }
            if (!airborne && inFlight)
            {
                landingTime = 0f;
                landingWeight = jumpWeight;
            }
            inFlight = airborne;

            string next = (swinging || swingRemaining > 0f) ? "Mine" :
                running ? "Run" : moving ? "Walk" : "Idle";
            if (active != next)
            {
                active = next;
                time = 0;
                Connect(0, next);
            }
            if (swinging) time = 0;

            if (tool && tool.activeSelf != (next == "Mine")) tool.SetActive(next == "Mine");
            AnimationClipPlayable pose = poses[next];
            float length = pose.GetAnimationClip().length;
            float rate = next == "Mine" ? length / Mathf.Max(.42f, swing.SwingInterval) :
                moving ? Mathf.Clamp(speed / (running ? 2.6f : .92f) / 1.65f, .7f, 1.8f) : 1f;
            pose.SetTime(next == "Mine" ? Mathf.Min(time, length) :
                useClipCadence && moving ? stridePhase * length : Mathf.Repeat(time, length));

            // These clips have 26 intervals: toes leave at 5, touch at 20,
            // knees compress at 21 and the recovery ends at 26.
            float phase = 0f;
            float compression = 0f;
            if (airborne)
            {
                airTime += dt;
                jumpWeight = Mathf.SmoothStep(0f, 1f, airTime / .085f);
                phase = Mathf.Clamp01(.5f - .5f * player.JumpVelocityRatio);
                float frame = Mathf.Lerp(5f, 19.8f, phase);
                SampleJump(frame);
            }
            else if (jumpWeight > 0f)
            {
                float t = Mathf.Clamp01(landingTime / .18f);
                jumpWeight = landingWeight * (1f - Mathf.SmoothStep(0, 1, t));
                SampleJump(Mathf.Lerp(20f, 26f, t));
                compression = Mathf.Sin(Mathf.PI * Mathf.Min(1, t * 1.8f));
                landingTime += dt;
            }


            float overlay = 0f;
            if (next == "Mine" && jumpWeight > 0f)
            {
                // Sample the original strike before blending in the jump. Keep the
                // resulting local rotations so the tool follows the animated wrist.
                mixer.SetInputWeight(0, 1f);
                mixer.SetInputWeight(1, 0f);
                graph.Evaluate(0);
                for (int i = 0; i < upperBody.Length; i++)
                    swingPose[i] = upperBody[i].localRotation;
                float blend = Mathf.Min(time, length - time) / (rate * .06f);
                overlay = Mathf.SmoothStep(0f, 1f, blend);
            }

            mixer.SetInputWeight(0, 1f - jumpWeight);
            mixer.SetInputWeight(1, jumpWeight);
            graph.Evaluate(0);
            if (overlay > 0f)
                for (int i = 0; i < upperBody.Length; i++)
                    upperBody[i].localRotation = Quaternion.Slerp(upperBody[i].localRotation, swingPose[i], overlay);
            if (jumpWeight > 0f)
            {
                // The motor already supplies the complete world-space arc.
                // Keep the animated foot tuck but remove the clip's second rise.
                Vector3 up = player.transform.up;
                float excess = Vector3.Dot(hips.position - visual.transform.position, up) - hipHeight;
                if (excess > 0f && airborne) hips.position -= up * excess;
                float lean = jumpName == "JumpRun" ? 18f : jumpName == "JumpWalk" ? 12f : 5f;
                float forward = airborne ? lean + 6f * phase : 18f + 8f * compression;
                spine.rotation = Quaternion.AngleAxis(forward * jumpWeight * (1f - overlay), player.transform.right) * spine.rotation;
            }
            time += dt * rate;
        }

        private void Connect(int slot, string clip)
        {
            if (mixer.GetInput(slot).IsValid()) graph.Disconnect(mixer, slot);
            graph.Connect(poses[clip], 0, mixer, slot);
        }

        private void SampleJump(float frame)
        {
            AnimationClipPlayable jump = poses[jumpName];
            jump.SetTime(jump.GetAnimationClip().length * frame / 26f);
        }

        internal void Suspend()
        {
            if (cameraMoved && camera) camera.localPosition = eye;
            cameraMoved = false;
            if (visual) visual.SetActive(false);
            if (showingBody && swing) swing.SetFirstPersonVisible(true);
            showingBody = false;
        }

        internal void Dispose()
        {
            Suspend();
            if (graph.IsValid()) graph.Destroy();
        }
    }
}
