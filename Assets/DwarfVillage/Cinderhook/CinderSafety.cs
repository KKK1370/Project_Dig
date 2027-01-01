using UnityEngine;
[RequireComponent(typeof(CharacterController))]
public sealed class CinderSafety : MonoBehaviour
{
    Vector3 start;
    Quaternion heading;
    CharacterController motor;
    void Awake(){
        start=transform.position;
        heading=transform.rotation;
        motor=GetComponent<CharacterController>();
    }
    void LateUpdate(){
        // The lava runs are walkable. Only recover from a fall below the entire map.
        if(transform.position.y>-4f) return;
        motor.enabled=false;
        transform.SetPositionAndRotation(start,heading);
        motor.enabled=true;
    }
}
