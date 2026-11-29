#include "CoastGameMode.h"
#include "CoastCharacter.h"

void ACoastGameMode::AdvanceIdentityReview(ACoastCharacter& Character)
{
    const int32 Frame = CapturedWalkFrames;
    if (Frame == 0)
    {
        Character.OrbitArmTarget=660;
        UE_LOG(LogTemp, Display, TEXT("CAL_IDENTITY_IDLE"));
    }
    if (Frame == 45) { UE_LOG(LogTemp, Display, TEXT("CAL_IDENTITY_WALK")); }
    if (Frame >= 45 && Frame < 116)
    {
        WalkTowards(Character,FVector(560,-667,0));
    }
    if (Frame == 116)
    {
        Character.StartRun();
        UE_LOG(LogTemp, Display, TEXT("CAL_IDENTITY_RUN"));
    }
    if (Frame >= 116 && Frame < 192)
    {
        WalkTowards(Character,FVector(1370,-672,0));
    }
    if (Frame == 192)
    {
        Character.StopRun();
        UE_LOG(LogTemp, Display, TEXT("CAL_IDENTITY_ORBIT"));
    }
    if (Frame >= 192 && Frame < 307)
    {
        if (Frame > 207 && Frame < 265) { WalkTowards(Character,FVector(1460,-680,0)); }
        Character.ApplyOrbitInput(FVector2D(.78,0),GetWorld()->GetDeltaSeconds(),false);
    }
    if (Frame == 310)
    {
        Character.ResetOrbit();
        OpenReviewDialogue(Character,TEXT("Ivo"),635.0f);
        UE_LOG(LogTemp, Display, TEXT("CAL_IDENTITY_INTERACTION %s"), Character.HasDialogue() ? TEXT("yes") : TEXT("no"));
    }
}
