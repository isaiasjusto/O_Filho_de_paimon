#include "CoastGameMode.h"
#include "CoastCharacter.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/PlayerInput.h"

void ACoastGameMode::AdvanceInputAudit(ACoastCharacter& Character, APlayerController& Player, float DeltaSeconds)
{
    ++InputFrame;
    const auto Key = [&](const FKey& Button, EInputEvent Event)
    {
        Player.InputKey(FInputKeyParams(Button,Event,Event==IE_Pressed ? 1.0 : 0.0,Button.IsGamepadKey()));
    };
    if (InputFrame==9) { Key(EKeys::Enter,IE_Pressed); }
    if (InputFrame==11) { Key(EKeys::Enter,IE_Released); }
    if (InputFrame==18)
    {
        bTitleViaKeyboard=!Character.HasMenu();
        Key(EKeys::A,IE_Pressed);
    }
    if (InputFrame>23 && InputFrame<50) { AuditWalkSpeed=FMath::Max(AuditWalkSpeed,float(Character.GetVelocity().Size2D())); }
    if (InputFrame==49) { Key(EKeys::LeftShift,IE_Pressed); }
    if (InputFrame>55 && InputFrame<78) { AuditRunSpeed=FMath::Max(AuditRunSpeed,float(Character.GetVelocity().Size2D())); }
    if (InputFrame==78)
    {
        Key(EKeys::A,IE_Released);
        Key(EKeys::LeftShift,IE_Released);
        AuditInitialYaw=Character.GetOrbitYaw();
    }
    if (InputFrame>=85 && InputFrame<114)
    {
        Player.InputKey(FInputKeyParams(EKeys::Gamepad_Right2D,FVector(.60,0,0),DeltaSeconds,1,true));
    }
    if (InputFrame==114)
    {
        Player.InputKey(FInputKeyParams(EKeys::Gamepad_Right2D,FVector::ZeroVector,DeltaSeconds,1,true));
        Key(EKeys::Gamepad_FaceButton_Right,IE_Pressed);
    }
    if (InputFrame==119)
    {
        bPauseViaGamepad=Character.HasMenu();
        Key(EKeys::Gamepad_FaceButton_Right,IE_Released);
    }
    if (InputFrame==124) { Key(EKeys::Gamepad_FaceButton_Bottom,IE_Pressed); }
    if (InputFrame==129) { Key(EKeys::Gamepad_FaceButton_Bottom,IE_Released); }
    if (InputFrame==138)
    {
        const float Yaw=FMath::Abs(FMath::FindDeltaAngleDegrees(AuditInitialYaw,Character.GetOrbitYaw()));
        UE_LOG(LogTemp,Display,TEXT("CAL_INPUT_AUDIT title=%d walk=%.1f run=%.1f yaw=%.1f pause=%d resumed=%d"),
            bTitleViaKeyboard,AuditWalkSpeed,AuditRunSpeed,Yaw,bPauseViaGamepad,!Character.HasMenu());
        RequestEngineExit(TEXT("Phase 4 input audit complete"));
    }
}
