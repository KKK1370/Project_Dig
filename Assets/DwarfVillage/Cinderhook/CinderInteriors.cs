using BornToDig.CharacterMVP;
using UnityEngine;
using UnityEngine.InputSystem;

// The rooms, porches and all their colliders are part of the village scene.
// Only the optional travel book changes player position. Walking never does.
public sealed class CinderInteriors : MonoBehaviour
{
    [System.Serializable]
    public class House
    {
        public Transform facade;
        public string title;
        public Transform room;
        public BoxCollider bed;
        public Transform threshold;
        public Vector3 porch;
        public float hallLength;
        public bool hillside;
    }

    public FpsCharacterController player;
    public CinderVillageTime clock;
    public House[] homes;
    CharacterController motor;
    Vector3 outside;
    Quaternion facing, look;
    int selected;
    bool browsing, visiting;
    float notice;
    bool byBed;
    static readonly int Foot = Shader.PropertyToID("_CinderhookFoot");
    Font localFont;
    GUIStyle label;

    void Awake()
    {
        motor = player.GetComponent<CharacterController>();
        notice = Time.unscaledTime + 5;
    }

    void Place(Vector3 p, Quaternion yaw, Quaternion pitch)
    {
        motor.enabled = false;
        player.transform.SetPositionAndRotation(p, yaw);
        var cam = player.PlayerCamera;
        cam.transform.localRotation = pitch;
        player.Configure(cam);
        motor.enabled = true;
        Physics.SyncTransforms();
    }

    void VisitPorch(int index)
    {
        if (!visiting)
        {
            outside = player.transform.position;
            facing = player.transform.rotation;
            look = player.PlayerCamera.transform.localRotation;
        }
        visiting = true;
        var home = homes[index];
        Place(home.porch, home.threshold.rotation, Quaternion.Euler(3,0,0));
        notice = Time.unscaledTime + 4;
    }

    void Browse(bool on)
    {
        browsing = on;
        player.SetGameplayInputEnabled(!on);
    }

    // Use the bed's own footprint, including rotated frames and bunk beds.
    // A player on a different floor or on the far side of a wall cannot rest.
    public bool NearBed(Vector3 feet)
    {
        foreach(var home in homes)
        {
            var bed=home.bed;
            if(!bed || !bed.enabled || !bed.gameObject.activeInHierarchy) continue;
            if((home.room.position-feet).sqrMagnitude>100f) continue;
            var local=home.room.InverseTransformPoint(feet);
            if(local.y<-.2f || local.y>.55f) continue;
            var edge=bed.ClosestPoint(feet+Vector3.up*.35f);
            if((edge-feet-Vector3.up*.35f).sqrMagnitude>1.25f*1.25f) continue;
            if(!Physics.Linecast(feet+Vector3.up*.9f, bed.bounds.center, out var hit,
                Physics.DefaultRaycastLayers, QueryTriggerInteraction.Ignore) || hit.collider==bed) return true;
        }
        return false;
    }

    void Update()
    {
        byBed=false;
        var kb = Keyboard.current;
        if (browsing)
        {
            if (kb == null) return;
            if (kb.hKey.wasPressedThisFrame || kb.escapeKey.wasPressedThisFrame) { Browse(false); return; }
            if (kb.downArrowKey.wasPressedThisFrame) selected=(selected+1)%homes.Length;
            else if (kb.upArrowKey.wasPressedThisFrame) selected=(selected+homes.Length-1)%homes.Length;
            else if (kb.leftArrowKey.wasPressedThisFrame || kb.rightArrowKey.wasPressedThisFrame)
            {
                int columns=(homes.Length+9)/10;
                int col=(selected/10 + (kb.rightArrowKey.wasPressedThisFrame?1:columns-1))%columns;
                selected=Mathf.Min(col*10+selected%10,homes.Length-1);
            }
            if (kb.enterKey.wasPressedThisFrame || kb.numpadEnterKey.wasPressedThisFrame)
            {
                Browse(false);
                VisitPorch(selected);
            }
            return;
        }
        if (!player.InputCaptured || !motor.isGrounded || Time.timeScale<=0 || !clock || clock.Resting) return;
        if (kb!=null && kb.hKey.wasPressedThisFrame) Browse(true);
        else if (visiting && kb!=null && kb.backspaceKey.wasPressedThisFrame)
        {
            visiting = false;
            notice = 0;
            Place(outside, facing, look);
        }
        else if(!clock.preview && NearBed(player.transform.position))
        {
            byBed=true;
            bool pressed=(kb!=null && kb.eKey.wasPressedThisFrame) ||
                (Gamepad.current!=null && Gamepad.current.buttonWest.wasPressedThisFrame);
            if(pressed && clock.TryRest()) byBed=false;
        }
    }

    void OnGUI()
    {
        if (Event.current.type != EventType.Repaint || (!browsing && !player.InputCaptured)) return;
        if (!browsing && !byBed && !(clock && clock.Resting) && Time.unscaledTime > notice) return;
        float scale = Mathf.Min(Screen.width / 1100f, Screen.height / 670f);
        if (scale <= 0) return;
        if (label == null)
        {
            localFont = Font.CreateDynamicFontFromOSFont(new[]{"Yu Gothic UI","Meiryo","Noto Sans CJK JP","Hiragino Sans","Arial"},22);
            label = new GUIStyle(GUI.skin.label){font = localFont,alignment = TextAnchor.MiddleCenter};
        }
        var old = GUI.color;
        float cx = Screen.width * .5f, cy = Screen.height * .5f;
        Color gold = new Color(1,.8f,.48f), ink = new Color(.095f,.072f,.066f,.96f);
        Rect Area(float x,float y,float w,float h) => new Rect(cx+x*scale,cy+y*scale,w*scale,h*scale);
        void Fill(Rect r,Color c) { GUI.color = c; GUI.DrawTexture(r,Texture2D.whiteTexture); }
        void Caption(Rect r,string s,int size, Color color)
        {
            GUI.color = Color.white;
            label.normal.textColor = color;
            label.fontSize = Mathf.Max(10,Mathf.RoundToInt(size*scale));
            GUI.Label(r,s,label);
        }
        if (browsing)
        {
            Fill(Area(-497,-275,994,550),ink);
            Fill(Area(-497,-275,994,3),gold);
            Caption(Area(-480,-265,960,52),"シンダーフックの訪問帳",26,gold);
            float width=962f/Mathf.CeilToInt(homes.Length/10f);
            for (int i=0;i<homes.Length;i++)
            {
                var rect = Area(-481+i/10*width,-199+i%10*40,width-4,38);
                if (i==selected) Fill(rect,new Color(.16f,.37f,.37f));
                Caption(rect,(i+1).ToString("00")+"   "+homes[i].title,17,i==selected?gold:Color.white);
            }
            Caption(Area(-490,211,980,42),"矢印キー  選ぶ       Enter  玄関前へ       H  閉じる       15〜29 は崖の上　 30〜37 は新しい家",17,gold);
        }
        else
        {
            var hint = visiting ? homes[selected].title+"     [ Backspace ] 訪問前の場所へ" : "[ H ]   村の訪問帳     [ E ]   ベッドのそばで休む";
            if(clock && clock.Resting)hint=CinderVillageTime.Label(clock.NextPeriod)+"まで休んでいます…";
            else if(byBed){
                var key=Gamepad.current!=null?"[ E / X・□ ]":"[ E ]";
                hint=key+"   "+CinderVillageTime.Label(clock.NextPeriod)+"まで休む";
            }
            float width = Mathf.Min(790,50+hint.Length*18);
            var rect = Area(-width*.5f,0,width,43);
            rect.y = Screen.height - 90*scale;
            Fill(rect,ink);
            Caption(rect,hint,18,gold);
        }
        GUI.color = old;
    }

    void LateUpdate()
    {
        var p = player.transform.position;
        Shader.SetGlobalVector(Foot, new Vector4(p.x,p.y,p.z,1));
    }

    void OnDestroy()
    {
        if (localFont) Destroy(localFont);
        Shader.SetGlobalVector(Foot, Vector4.zero);
    }
}
