using System.Collections.Generic;
using UnityEngine;
using static UnityEngine.Mathf;
using V=UnityEngine.Vector3;

public sealed partial class CinderCompany {
    Transform specimen,pick,stone,trunk,packet;
    // One small, flat-shaded mesh per tool, all using the existing village
    // material. No per-character copies, dynamic lights, rigidbodies or textures.
    sealed class Kit {
        readonly List<V> points=new List<V>(352);
        readonly List<Color32> colors=new List<Color32>(352);
        readonly List<int> triangles=new List<int>(528);
        void Quad(V a,V b,V c,V d,int rgb,byte tag){
            int n=points.Count;
            points.Add(a);points.Add(b);points.Add(c);points.Add(d);
            var color=new Color32((byte)(rgb>>16),(byte)(rgb>>8),(byte)rgb,tag);
            for(int j=0;j<4;j++)colors.Add(color);
            triangles.Add(n);triangles.Add(n+1);triangles.Add(n+2);
            triangles.Add(n);triangles.Add(n+2);triangles.Add(n+3);
        }
        public void Box(V center,float w,float h,float d,int color,byte tag=0,float angle=0){
            var rot=Quaternion.AngleAxis(angle,V.forward);
            V x=rot*V.right*w*.5f,y=rot*Y*h*.5f,z=V.forward*d*.5f;
            void Faces(V dx,V dy,V dz){
                V p=center+dz,q=center-dz;
                Quad(p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy,color,tag);
                Quad(q-dx-dy,q-dx+dy,q+dx+dy,q+dx-dy,color,tag);
            }
            Faces(x,y,z);Faces(y,z,x);Faces(z,x,y);
        }
        public void Gem(V p,float r,float h){
            int[] tints={0x3ed5bf,0x278b9a,0x75ead2,0x40b4c5,0x318f99,0x71d9dc};
            for(int j=0;j<6;j++){
                V a=Turn(j*60)*V.forward*r,b=Turn((j+1)*60)*V.forward*r;
                V rim=p+Y*h*.62f,tip=p+Y*h+V.right*r*.22f;
                Quad(p+a,p+b,rim+b,rim+a,tints[j],0);
                Quad(rim+a,rim+b,tip+b*.07f,tip+a*.07f,j%2==0?0xa7ebcb:0x50b2c3,23);
                Quad(p+b,p+a,p+a*.01f,p+b*.01f,0x23556a,0);
            }
        }
        public Mesh Finish(string label){
            var m=new Mesh{name=label};
            m.SetVertices(points);m.SetColors(colors);m.SetTriangles(triangles,0);
            m.RecalculateNormals();m.UploadMeshData(false);
            points.Clear();colors.Clear();triangles.Clear();return m;
        }
    }
    void Tools(){
        var kit=new Kit();
        Transform Build(string label){
            var item=CopyProp(folk[14].tool,label);
            item.GetComponent<MeshFilter>().sharedMesh=kit.Finish(label);
            item.GetComponent<MeshRenderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            return item;
        }
        kit.Gem(new V(-.021f,-.048f,.01f),.074f,.21f);
        kit.Gem(new V(.057f,-.046f,.007f),.049f,.136f);
        kit.Gem(new V(-.061f,-.035f,-.04f),.039f,.128f);
        kit.Box(V.zero-Y*.047f,.178f,.047f,.14f,0x3c4754);
        kit.Box(V.zero-Y*.034f,.181f,.015f,.141f,0xeeb653,4);
        specimen=Build("Twin cut jade");
        kit.Box(new V(-.038f,0,0),.587f,.037f,.038f,0x894828);
        kit.Box(new V(.218f,0,0),.085f,.101f,.069f,0x24334b,4);
        kit.Box(new V(.179f,0,0),.036f,.077f,.079f,0xffbe4c,4);
        kit.Box(new V(-.315f,0,0),.043f,.05f,.05f,0xe59137,4);
        for(int s=-1;s<=1;s+=2){
            kit.Box(new V(.206f,s*.105f,0),.06f,.143f,.06f,0x688fa8,4,s*10);
            kit.Box(new V(.174f,s*.199f,0),.039f,.079f,.048f,0xb1d6dc,4,s*35);
            kit.Box(new V(.139f,s*.238f,0),.021f,.048f,.032f,0xe0f8ff,4,s*53);
        }
        pick=Build("Iron hand pick");
        kit.Box(V.zero,.105f,.052f,.062f,0xb58a61);
        kit.Box(Y*.024f,.111f,.025f,.068f,0xd6d9c2);
        stone=Build("Honing block");
        // Metal straps and handles are part of the box mesh.
        kit.Box(V.zero,.475f,.278f,.486f,0x4c2b1f);
        for(int j=-1;j<=1;j++)
            kit.Box(Y*(j*.092f),.49f,.084f,.494f,j==0?0xbd6a36:0x9e502a);
        for(int s=-1;s<=1;s+=2){
            kit.Box(new V(0,s*.147f,0),.52f,.034f,.511f,0x653826);
            kit.Box(new V(s*.173f,0,0),.043f,.338f,.522f,0x344354,4);
            kit.Box(new V(0,0,s*.287f),.427f,.042f,.047f,0xf2a857,4);
            for(int j=-1;j<=1;j+=2){
                kit.Box(new V(s*.245f,0,j*.171f),.024f,.303f,.041f,0x344354,4);
                kit.Box(new V(j*.18f,0,s*.265f),.045f,.051f,.084f,0x874625);
            }
            kit.Box(new V(s*.257f,0,0),.024f,.108f,.106f,0xe4a44a,4);
        }
        trunk=Build("Bound freight");
        kit.Box(V.zero,.142f,.105f,.118f,0xc88b52);
        kit.Box(V.zero,.023f,.11f,.125f,0xffdda1);
        kit.Box(V.zero,.148f,.11f,.024f,0xffdda1);
        packet=Build("Twine parcel");
    }
    static void ReleaseTool(Transform tool){
        if(tool)Destroy(tool.GetComponent<MeshFilter>().sharedMesh);
    }
}
