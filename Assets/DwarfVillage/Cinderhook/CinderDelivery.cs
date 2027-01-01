using UnityEngine;
using V=UnityEngine.Vector3;

public sealed class CinderDelivery:MonoBehaviour {
    public CinderWalker carrier;
    public CinderVillageTime town;
    public Transform billet,drop;
    float transfer;
    int leg;
    public int Delivered{get;private set;}
    public bool Carrying=>leg==1||transfer>.01f;
    void LateUpdate(){if(!town.preview)Move(Time.deltaTime);}
    public void Move(float dt){
        var path=carrier.trail;
        var p=carrier.transform.position;
        bool take=(p-path[0]).sqrMagnitude<.026f;
        bool put=(p-path[^1]).sqrMagnitude<.0625f;
        if(!carrier.enabled){leg=0;transfer=0;}
        if(leg==0&&take&&town.smith.enabled&&carrier.enabled)leg=1;
        if(leg==1&&put){leg=2;Delivered++;}
        if(leg==2&&!put){leg=0;transfer=0;}
        bool visible=leg!=0||(town.smith.enabled&&carrier.enabled);
        if(billet.gameObject.activeSelf!=visible)billet.gameObject.SetActive(visible);
        if(!visible)return;
        transfer=Mathf.MoveTowards(transfer,leg,dt*1.84f);
        V tray=carrier.body.TransformPoint(new V(0,.081f,.198f));
        V forge=town.smith.sparks.transform.position+V.up*.05f;
        V target=drop.position;
        if((take||put)&&carrier.AtTerminal){
            V look=V.ProjectOnPlane((take?forge:target)-p,V.up);
            if(look.sqrMagnitude>.01f)carrier.transform.rotation=Quaternion.RotateTowards(carrier.transform.rotation,Quaternion.LookRotation(look),dt*433);
        }
        float hold=1-Mathf.Abs(transfer-1);
        if(hold>0){
            for(int i=0;i<2;i++){
                var arm=carrier.sleeves[i];
                arm.localRotation=Quaternion.Slerp(arm.localRotation,Quaternion.Euler(-81,0,i==0?19:-19),hold);
            }
        }
        billet.position=(transfer<=1?V.Lerp(forge,tray,transfer):V.Lerp(tray,target,transfer-1))+V.up*(.14f*Mathf.Sin(hold*Mathf.PI));
        billet.rotation=Quaternion.Slerp(transfer<=1?town.smith.transform.rotation:drop.rotation,carrier.transform.rotation,hold);
    }
}
