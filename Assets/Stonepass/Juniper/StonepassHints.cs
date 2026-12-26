using BornToDig.CharacterMVP;
using BornToDig.MiningSkillMVP;
using UnityEngine;
using UnityEngine.InputSystem;

// This component is present only in the Stonepass scene.
[DisallowMultipleComponent]
public sealed class StonepassHints : MonoBehaviour
{
    private CharacterMvpHud controls;
    private MiningSkillProgression skills;
    private bool hidden = true;

    private void Start()
    {
        controls = FindAnyObjectByType<CharacterMvpHud>();
        skills = FindAnyObjectByType<MiningSkillProgression>();
        SetHidden(hidden);
    }

    private void OnEnable() => SetHidden(hidden);

    private void Update()
    {
        if (Keyboard.current != null && Keyboard.current.f1Key.wasPressedThisFrame)
            Toggle();
    }

    public void Toggle()
    {
        hidden = !hidden;
        SetHidden(hidden);
    }

    private void SetHidden(bool value)
    {
        if (controls) controls.HideControlHints = value;
        if (skills) skills.HideCompactHud = value;
    }

    private void OnDisable() => SetHidden(false);
}
