using System;
using System.Linq;
using UnityEngine;
using UnityEditor;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.LowLevel;
using BornToDig.CharacterMVP;
using BornToDig.VoxelMining;
using Object = UnityEngine.Object;

namespace BornToDig.EditorTools
{
    // Run in batch mode without -quit. Never save scene changes.
    [InitializeOnLoad]
    public static class DwarfViewVerifier
    {
        private const string Pending = "BornToDig.VerifyingDwarf";
        private static int step, startFrame;
        private static double deadline;
        private static Keyboard keyboard;
        private static Mouse mouse;
        private static Vector3 eye;
        private static bool swung;
        private static float floorY, idleHip, peak, rise, landedAt, minHip;
        private static int jumpIndex;
        private static Transform hips;
        private static bool started;
        private static BornToDig.Destructibles.DestructiblePebble target;
        private static Quaternion firstGrip;
        private static float arc;

        static DwarfViewVerifier()
        {
            if (Application.isBatchMode && SessionState.GetBool(Pending, false))
                EditorApplication.playModeStateChanged += OnState;
        }

        public static void VerifyBatch()
        {
            if (!Application.isBatchMode) throw new InvalidOperationException("Batch only");
            try
            {
                Debug.Log(PebbleRockTestVerifier.VerifyEditMode());
                var clips = Resources.LoadAll<AnimationClip>("BornToDig/Dwarf");
                Debug.Log("DWARF_CLIPS " + string.Join(", ",clips.Select(c=>c.name)));
                foreach (var name in new[] {"Idle","Run","Walk","Mine","Jump","JumpWalk","JumpRun","Carry","Pickup","Death","LookAround"})
                    Require(clips.Any(c=>c.name.Split('|').Last()==name), "Missing " + name);
                SessionState.SetBool(Pending, true);
                EditorApplication.playModeStateChanged -= OnState;
                EditorApplication.playModeStateChanged += OnState;
                EditorApplication.EnterPlaymode();
            }
            catch (Exception e) { Debug.LogException(e); EditorApplication.Exit(1); }
        }

        private static void OnState(PlayModeStateChange state)
        {
            if (state == PlayModeStateChange.EnteredPlayMode)
            {
                deadline = EditorApplication.timeSinceStartup + 60;
                startFrame = Time.frameCount;
                EditorApplication.update += Tick;
            }
            if (state == PlayModeStateChange.EnteredEditMode)
            {
                SessionState.EraseBool(Pending);
                EditorApplication.Exit(SessionState.GetInt(Pending+".exit",1));
            }
        }

        private static void Require(bool condition, string reason)
        {
            if (!condition) throw new InvalidOperationException(reason);
        }
        private static void Tick()
        {
            try
            {
                Require(EditorApplication.timeSinceStartup < deadline,"Dwarf switch timeout at step "+step);
                if (Time.frameCount-startFrame < (step==4 ? 1 : 4)) return;
                var player = Object.FindAnyObjectByType<FpsCharacterController>();
                Require(player && player.PlayerCamera,"Missing FPS player");
                var cam = player.PlayerCamera;
                if (step==0 && !player.InputCaptured) return;
                var slot = player.GetComponent<DwarfVisualSlot>();
                var root = player.GetComponentsInChildren<Transform>(true).FirstOrDefault(t=>t.name=="Equipment_R");
                if (step==0)
                    Debug.Log("DWARF_NODES "+string.Join(",",player.GetComponentsInChildren<Transform>(true).Select(t=>t.name)));
                Require(slot && root && root.parent.name.Split(' ')[0]=="Hand.R","Missing slot / equipment");
                Require(Camera.allCamerasCount==1 && Object.FindObjectsByType<AudioListener>().Length==1 &&
                    Object.FindObjectsByType<FpsCharacterController>().Length==1 &&
                    cam.GetComponent<MiningTool>() && player.GetComponent<CharacterMvpHud>(), "Camera/player/HUD/MiningTool invariant");
                if (step==0)
                {
                    Require(!root.gameObject.activeInHierarchy && player.InputCaptured,"Initial FPS state");
                    eye=cam.transform.localPosition;
                    var config = Object.Instantiate(InputSystem.settings);
                    config.editorInputBehaviorInPlayMode = InputSettings.EditorInputBehaviorInPlayMode.AllDeviceInputAlwaysGoesToGameView;
                    config.backgroundBehavior = InputSettings.BackgroundBehavior.IgnoreFocus;
                    config.updateMode = InputSettings.UpdateMode.ProcessEventsManually;
                    InputSystem.settings = config;
                    var loop = UnityEngine.LowLevel.PlayerLoop.GetCurrentPlayerLoop();
                    var systems = loop.subSystemList.ToList();
                    systems.Insert(0, new UnityEngine.LowLevel.PlayerLoopSystem {
                        type = typeof(DwarfViewVerifier),
                        updateDelegate = () => InputSystem.Update()
                    });
                    loop.subSystemList=systems.ToArray();
                    UnityEngine.LowLevel.PlayerLoop.SetPlayerLoop(loop);
                    keyboard=InputSystem.AddDevice<Keyboard>();
                    mouse=InputSystem.AddDevice<Mouse>();
                    keyboard.MakeCurrent();
                    InputSystem.QueueStateEvent(keyboard,new KeyboardState(Key.V));
                }
                else if (step==1)
                {
                    Debug.Log("DWARF_SWITCH key="+keyboard.vKey.isPressed+" captured="+player.InputCaptured+" body="+root.gameObject.activeInHierarchy+" offset="+cam.transform.localPosition+" scale="+Time.timeScale);
                    Require(root.gameObject.activeInHierarchy && Vector3.Distance(eye,cam.transform.localPosition)>1,"V did not show TPS");
                    var skin=player.GetComponentsInChildren<SkinnedMeshRenderer>();
                    Require(skin.Length>=7,"Dwarf mesh count");
                    Debug.Log("DWARF_TPS distance="+Vector3.Distance(eye,cam.transform.localPosition)+" height="+skin.First(x=>x.name=="Head").bounds.center.y+" shader="+skin[0].sharedMaterial.shader.name);
                    InputSystem.QueueStateEvent(keyboard,new KeyboardState());
                    InputSystem.QueueStateEvent(mouse,new MouseState().WithButton(MouseButton.Left));
                }
                else if (step==2)
                {
                    swung |= root.childCount>0 && root.GetChild(0).gameObject.activeInHierarchy;
                    if (!swung && Time.frameCount-startFrame<18) return;
                    Require(swung,"Mining tool not shown");
                    InputSystem.QueueStateEvent(mouse,new MouseState());
                    slot.EquipThirdPersonTool(Resources.Load<GameObject>("BornToDig/Hammer"));
                }
                else if (step==3)
                {
                    Require(root.childCount==1 && root.GetChild(0).name.Contains("Hammer"),"Tool swap");
                    slot.EquipThirdPersonTool(Resources.Load<GameObject>("BornToDig/Pickaxe"));
                    Time.captureFramerate=60;
                    InputSystem.QueueStateEvent(keyboard,new KeyboardState());
                }
                else if (step==4)
                {
                    var motor=player.GetComponent<CharacterController>();
                    if (!started)
                    {
                        if(Time.frameCount-startFrame<42 || !motor.isGrounded) return;
                        hips=player.GetComponentsInChildren<Transform>(true).First(t=>t.name=="Hips");
                        floorY=player.transform.position.y;
                        idleHip=hips.position.y-floorY;
                        peak=rise=landedAt=0;
                        minHip=idleHip;
                        InputSystem.QueueStateEvent(keyboard, jumpIndex==0 ? new KeyboardState(Key.Space) :
                            jumpIndex==1 ? new KeyboardState(Key.Space,Key.W) : new KeyboardState(Key.Space,Key.LeftShift,Key.S));
                        started=true;
                        startFrame=Time.frameCount;
                        return;
                    }
                    int age=Time.frameCount-startFrame;
                    if(age==6)
                    {
                        Require(!motor.isGrounded,"Expected airborne input");
                        var mining=cam.GetComponent<MiningTool>();
                        Debug.Log($"DWARF_INPUT cursor={Cursor.lockState} enabled={mining.isActiveAndEnabled}");
                        // Batch mode has no focused Game view to lock the OS cursor.
                        if(Cursor.lockState!=CursorLockMode.Locked)
                        {
                            var settings=new SerializedObject(mining);
                            settings.FindProperty("requirePreviouslyLockedCursor").boolValue=false;
                            settings.ApplyModifiedPropertiesWithoutUndo();
                        }
                        var block = new GameObject("Air mining test target");
                        block.transform.position = cam.transform.parent.TransformPoint(eye) + cam.transform.forward * 2f;
                        block.AddComponent<BoxCollider>().size = new Vector3(.6f,1.2f,.6f);
                        target = block.AddComponent<BornToDig.Destructibles.DestructiblePebble>();
                        target.Configure(100f,null);
                        Physics.SyncTransforms();
                        InputSystem.QueueStateEvent(mouse,new MouseState().WithButton(MouseButton.Left));
                        arc=0f;
                    }
                    if(age==9)
                    {
                        InputSystem.QueueStateEvent(mouse,new MouseState());
                        Require(!motor.isGrounded && target.CurrentHitPoints < target.HitPoints,"No airborne damage");
                        firstGrip=root.rotation;
                    }
                    if(age>=9 && age<=26)
                    {
                        Require(!motor.isGrounded && root.childCount==1 && root.GetChild(0).gameObject.activeInHierarchy,"No airborne tool");
                        arc=Mathf.Max(arc,Quaternion.Angle(firstGrip,root.rotation));
                        if(age==26)
                        {
                            Debug.Log($"DWARF_AIR mode={jumpIndex} damage={target.HitPoints-target.CurrentHitPoints:F2} arc={arc:F1}");
                            Require(arc>35f,"No airborne swing");
                            Object.Destroy(target.gameObject);
                        }
                    }
                    if(age==10) InputSystem.QueueStateEvent(keyboard,new KeyboardState());
                    float y=player.transform.position.y;
                    float local=hips.position.y-y;
                    if(!motor.isGrounded)
                    {
                        peak=Mathf.Max(peak,y-floorY);
                        rise=Mathf.Max(rise,local-idleHip);
                    }
                    else if(peak>.2f)
                    {
                        if(landedAt==0) landedAt=age;
                        minHip=Mathf.Min(minHip,local);
                        if(age-landedAt<15) return;
                        Debug.Log($"DWARF_JUMP mode={jumpIndex} y={peak:F3} hip={idleHip:F3} extraRise={rise:F3} compression={idleHip-minHip:F3}");
                        Require(peak>.8f && peak<1.15f && rise<.06f && idleHip-minHip>.025f,"Jump height or landing");
                        started=false;
                        startFrame=Time.frameCount;
                        if(++jumpIndex<3) return;
                        InputSystem.QueueStateEvent(keyboard,new KeyboardState(Key.V));
                    }
                    else { Require(age<65,"No jump"); return; }
                    if(started) return;
                }
                else
                {
                    Require(!root.gameObject.activeInHierarchy && Vector3.Distance(eye,cam.transform.localPosition)<.001f,"FPS restore");
                    Debug.Log("DWARF_VIEW_PASS FPS > TPS > mining > swap > FPS");
                    Finish(0);return;
                }
                step++;startFrame=Time.frameCount;
            }
            catch(Exception ex){Debug.LogException(ex);Finish(1);}
        }
        private static void Finish(int code)
        {
            EditorApplication.update -= Tick;
            Time.captureFramerate=0;
            if(keyboard!=null) InputSystem.RemoveDevice(keyboard);
            if(mouse!=null) InputSystem.RemoveDevice(mouse);
            SessionState.SetInt(Pending+".exit",code);
            EditorApplication.ExitPlaymode();
        }
    }
}
