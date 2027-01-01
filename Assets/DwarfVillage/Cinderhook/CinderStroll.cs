using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    // Only resolve traffic near an actual outing. A side step must have
    // a floor, ample head room and clearance from *all* nearby actors.
    readonly V[] nearby=new V[45];
    readonly float[] radius=new float[45];
    int nearCount;
    bool SafeStep(ref V p,V lane){
        if((p-lane).sqrMagnitude<.0001f)return true;
        if(!Physics.Raycast(p+Y*.225f,-Y,out var floor,.47f,Physics.DefaultRaycastLayers,QueryTriggerInteraction.Ignore)
            ||floor.normal.y<.78f||Abs(floor.point.y-lane.y)>.132f)return false;
        p.y=floor.point.y+.012f;
        return !Physics.CheckCapsule(p+Y*.408f,p+Y*.82f,.35f,Physics.DefaultRaycastLayers,QueryTriggerInteraction.Ignore);
    }
    bool Room(V p){
        for(int a=0;a<nearCount;a++){
            V d=nearby[a]-p;d.y=0;
            if(d.sqrMagnitude<radius[a]*radius[a])return false;
        }
        return true;
    }
    // Stop the approaching commuter before they press a guest into a wall.
    public int GuestTraffic(V p,V next){
        if(trips==null)return 1;
        int result=1;
        foreach(var t in trips){
            if(t.slot<0)continue;
            V pos=posts[t.slot].root.position,d=pos-next;
            if(Abs(d.y)>.75f)continue;
            d.y=0;
            if(d.sqrMagnitude>1.7f)continue;
            V current=pos-p;current.y=0;
            if(d.sqrMagnitude>=current.sqrMagnitude)continue;
            // Let a returning guest clear a narrow landing. Back along the
            // sampled commute only until the landing becomes available.
            if(t.wait>.46f&&t.returning)return -1;
            if(d.sqrMagnitude<(t.wait>.26f?.44f:.60f))result=0;
        }
        return result;
    }
    bool ClearWay(Trip t,ref V p,V forward,float dt,float left,bool seat=false){
        V lane=p,old=posts[t.slot].root.position,tangent=V.Cross(Y,forward);
        nearCount=0;
        float width=0,side=1;
        for(int k=-1;k<posts.Length;k++){
            if(k==t.slot)continue;
            V q=(k<0?town.player:posts[k].root).position,d=q-lane;
            if(Abs(d.y)>.84f)continue;
            d.y=0;if(d.sqrMagnitude>5.29f&&(q-old).sqrMagnitude>2.4f)continue;
            nearby[nearCount]=q;
            float min=radius[nearCount++]=k<0?.91f:t.wait>.26f?.645f:.735f;
            float laneOffset=V.Dot(d,tangent);
            float need=(min+.1f-Abs(laneOffset))*(1-S(Abs(V.Dot(d,forward)),.52f,1.53f));
            if(need<=width)continue;
            width=need;side=laneOffset>0?-1:1;
        }
        if(seat&&t.side.sqrMagnitude<.025f){
            if(!Room(lane)){p=old;t.wait+=dt;return false;}
            t.side=V.zero;t.wait=0;return true;
        }
        if(t.wait>.28f&&Room(lane)){
            // Rejoin the tested centre line after the other actor passes.
            // At a doorstep the floor can change height by a full stair.
            V next=V.MoveTowards(old,lane,dt*1.65f);
            if(Room(next)&&(SafeStep(ref next,lane)||
              ((next-lane).sqrMagnitude<1.6f&&Physics.Raycast(next+Y*.28f,-Y,.56f,Physics.DefaultRaycastLayers,QueryTriggerInteraction.Ignore)
                &&!Physics.CheckCapsule(next+Y*.49f,next+Y*.82f,.331f,Physics.DefaultRaycastLayers,QueryTriggerInteraction.Ignore)))){
                p=next;
                t.side=p-lane;t.side.y=0;
                if(t.side.sqrMagnitude>.025f){t.wait+=dt;return false;}
                t.wait=0;return true;
            }
        }
        if((width==0||nearCount==0)&&t.side==V.zero&&Room(p)){t.wait=0;return true;}
        if(t.side.sqrMagnitude>.04f)side=V.Dot(t.side,tangent)>0?1:-1;
        if(t.wait>1.1f&&Abs(V.Dot(t.side,tangent))<.3f)side=-side;
        V desired=lane+tangent*(side*Min(width,left*1.05f));
        var best=V.MoveTowards(old,desired,dt*2.04f);
        best.y=lane.y;
        if(t.wait>.56f&&width>0||!Room(best)||!SafeStep(ref best,lane)){
            // Test passing on either side and stepping back. Score candidates
            // before physics queries so the unobstructed case stays cheap.
            float score=999;
            for(int i=-1;i<16;i++){
                float yaw=PI*i*.125f;
                V probe=old+(i<0?V.zero:(forward*Cos(yaw)+tangent*(side*Sin(yaw)))*Min(.26f,dt*2.26f));
                probe.y=lane.y;
                for(int j=0;j<nearCount;j++){
                    V outwards=probe-nearby[j];outwards.y=0;
                    float space=radius[j];
                    if(outwards.sqrMagnitude<space*space)
                        probe=nearby[j]+outwards.normalized*(space+.01f);
                    probe.y=lane.y;
                }
                float cost=(probe-desired).sqrMagnitude+.74f*(probe-lane).sqrMagnitude;
                if(t.wait>.56f&&width>0)cost-=V.Dot(probe-old,forward)*2.4f;
                if(cost>=score||(probe-old).sqrMagnitude>Max(.133f,dt*dt*6.25f)||!Room(probe)||!SafeStep(ref probe,lane))continue;
                best=probe;score=cost;
            }
            if(score>=999){
                // A passer can move into the current spot in a single tick.
                // Check a wider fan when already crowded, never cross a wall.
                if(!Room(old)){
                    for(int k=0;k<20;k++){
                        float angle=PI*.1f*k;
                        V q=old+(forward*Cos(angle)+tangent*Sin(angle))*.36f;
                        if(!Room(q)||!SafeStep(ref q,lane))continue;
                        float cost=(q-desired).sqrMagnitude;
                        if(cost<score){best=q;score=cost;}
                    }
                }
                if(score>=999){p=old;t.wait+=dt;return false;}
            }
        }
        p=best;t.side=p-lane;t.side.y=0;
        float behind=V.Dot(t.side,forward);
        if(behind<-.31f||t.side.sqrMagnitude>1.60f||left<.16f&&t.side.sqrMagnitude>.026f){
            t.wait+=dt;
            return false;
        }
        t.wait=0;return true;
    }
    void GreetVisitor(Transform visitor,int slot,float beat,float rest){
        var host=posts[slot];
        V delta=host.root.InverseTransformPoint(visitor.position);
        if(delta.sqrMagnitude>8||Away(slot))return;
        // Let the host answer the greeting, keeping both hands free for
        // books, dishes and the other household animations.
        var face=host.parts[1].transform;
        float nod=Pulse(beat,.36f,.47f,.81f,.94f);
        var answer=Quaternion.Euler(4+nod*10*Sin(beat*36),Clamp(Facing(delta),-50,50),0);
        face.localRotation=Quaternion.Slerp(face.localRotation,answer,rest);
    }
    void FreePose(Trip t){
        var a=posts[t.slot];var who=a.occupant;
        var p=a.parts;
        var body=p[0].transform;var head=p[1].transform;
        var l=p[3].transform;var r=p[4].transform;
        float time=seconds+who.id*.73f;
        float beat=t.idle/Max(.1f,t.duration);
        float swing=Sin(t.phase)*t.pace;
        float rest=t.arrived?Pulse(beat,0,.13f,.83f,1):0;
        float nod=Sin(time*2.15f)*2,turn=Sin(time)*11,lean=0,bend=0,reach=0;
        float raiseL=0,raiseR=0,openL=0,openR=0;
        float sip=0;
        if(t.arrived){
            switch(t.path.kind){
                case Pastime.Stroll:
                    nod-=21*rest;turn+=42*rest*Sin(beat*6.28f);lean=6*rest;
                    break;
                case Pastime.Visit:
                    float wave=Pulse(beat,.07f,.19f,.38f,.51f);
                    float speak=Pulse(beat,.4f,.56f,.72f,.9f);
                    raiseR=wave*113+speak*49;openR=wave*(28+15*Sin(time*12));
                    raiseL=37*speak;nod+=rest*Sin(time*6)*9;bend=rest*6;
                    turn+=13*Sin(beat*9)*speak;
                    GreetVisitor(a.root,t.path.host,beat,rest);
                    break;
                case Pastime.Shop:
                    reach=.079f*rest;
                    raiseR=rest*(64+24*Sin(beat*3.14f));raiseL=rest*29;
                    bend=11*rest;nod+=14*rest+Sin(time*9)*rest*6;
                    break;
                case Pastime.Inn:
                    sip=Pulse(beat,.31f,.46f,.61f,.75f);
                    float toast=Pulse(beat,.06f,.17f,.23f,.36f);
                    raiseR=rest*38+toast*42+71*sip;raiseL=18*rest;
                    reach=.055f*rest+.066f*toast;nod-=sip*17;turn*=1-sip;lean=4*rest;
                    break;
                case Pastime.Detour:
                    turn+=rest*34;nod-=12*rest;break;
                case Pastime.Square:
                    float stretch=Pulse(beat,.17f,.29f,.45f,.58f);
                    raiseL=raiseR=128*stretch;openL=openR=57*stretch;
                    nod-=rest*19+stretch*13;turn+=31*rest*Sin(time*.79f);
                    lean=rest*Sin(time*1.5f)*7;
                    break;
            }
        }else{
            V d=a.root.InverseTransformPoint(town.player.position);
            if(d.sqrMagnitude<8&&d.z>.05f)turn+=Clamp(Facing(d),-48,48)*who.sociability;
        }
        body.localPosition=Y*(.224f+.004f*Sin(time*2.7f)+.024f*Abs(swing));
        body.localRotation=Quaternion.Euler(3*t.pace+bend,4*swing,lean-2*swing);
        head.localRotation=Quaternion.Euler(nod,turn,2.5f*Sin(time*1.53f));
        float blink=1-Abs(Repeat(time,3.57f)-.125f)*12;
        p[2].transform.localScale=new V(1,1-.96f*Clamp01(blink),1);
        l.localPosition=new V(-.182f,.105f,.014f);
        r.localPosition=new V(.182f,.105f,.014f+reach);
        l.localRotation=Quaternion.Euler(-8-raiseL-24*swing,0,-13-openL);
        r.localRotation=Quaternion.Euler(-8-raiseR+24*swing,0,13+openR);
        float perch=leisure[t.slot].bench?1-S(Min(t.progress,t.length-t.progress),0,.82f):0;
        for(int j=0;j<2;j++){
            float stride=j==0?-swing:swing;
            float lift=t.pace*Max(0,Cos(t.phase)*(j==0?-1:1));
            Transform leg=p[5+j].transform,boot=p[7+j].transform;
            leg.localPosition=new V(j==0?-.092f:.092f,.224f,0);
            leg.localRotation=Quaternion.Euler(Lerp(-34*stride-12*lift,-74,perch),0,(j==0?-6:6)*perch);
            boot.position=a.root.TransformPoint(leg.localPosition+new V(0,-.163f+.062f*lift,.105f*stride));
            boot.localPosition=V.Lerp(boot.localPosition,-Y*.163f,perch);
            boot.localRotation=Quaternion.Inverse(leg.localRotation);
        }
        bool buying=rest>.01f&&t.path.kind==Pastime.Shop;
        bool drinking=rest>.01f&&t.path.kind==Pastime.Inn;
        Show(t.coin,buying);Show(t.mug,drinking);
        if(buying||drinking){
            V grip=r.TransformPoint(0,-.136f,.013f);
            Transform prop=drinking?t.mug:t.coin;
            V pos=grip+a.root.forward*(drinking?.092f:.054f)+Y*(drinking?.035f:.056f);
            if(drinking)pos+=sip*(Y*.043f-a.root.right*.052f);
            float outwards=V.Dot(pos-a.root.position,a.root.forward);
            pos+=a.root.forward*Max(0,.29f*a.root.lossyScale.y-outwards);
            prop.SetPositionAndRotation(pos,a.root.rotation*Quaternion.Euler(drinking?-32*sip:35,0,0));
            prop.localScale=V.one*Min(1,rest*2.5f)*(drinking?.94f:1.35f);
        }
    }
}
