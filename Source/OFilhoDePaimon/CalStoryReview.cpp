#include "CoastGameMode.h"
#include "CoastCharacter.h"
#include "CalResident.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"

bool ACoastGameMode::OpenReviewDialogue(ACoastCharacter& Character, FName Resident, float Distance)
{
    Character.CloseDialogue();
    for (TActorIterator<ACalResident> It(GetWorld()); It; ++It)
    {
        if (It->GetDialogueId() != Resident) { continue; }
        const FVector At = It->GetActorLocation();
        for (int32 Angle=0; Angle<360; Angle+=45)
        {
            const FVector Approach = At + FRotator(0,Angle,0).Vector()*105.0 + FVector(0,0,77);
            if (Character.TeleportTo(Approach,Character.GetActorRotation()) && Character.NearbyResident() == *It)
            {
                Character.GetCharacterMovement()->StopMovementImmediately();
                Character.bHasLastLocation=false;
                Character.OrbitArmTarget=Distance;
                return Character.TryResidentInteraction();
            }
        }
        break;
    }
    return false;
}

void ACoastGameMode::AdvanceStoryReview(ACoastCharacter& Character)
{
    const int32 Frame = CapturedWalkFrames;
    if (Frame == 0) { Character.OpenTitle(); }
    if (Frame == 36) { Character.ActivateMenuItem(0); }
    if (Frame < 55) { return; }

    struct FScene
    {
        FName Resident;
        FName Acquired;
        bool bChoice;
    };
    const FScene Scenes[] = {
        {TEXT("Elias"), NAME_None, false},
        {TEXT("Ivo"), TEXT("AcordoDoCais"), false},
        {TEXT("Amaro"), TEXT("RelatoDoMar"), false},
        {TEXT("Elias"), TEXT("MarcoRaspado"), true},
        {TEXT("Ivo"), TEXT("TrilhaMarcada"), true}
    };
    const int32 SceneIndex = (Frame-55)/147;
    const int32 Beat = (Frame-55)%147;
    if (SceneIndex >= UE_ARRAY_COUNT(Scenes))
    {
        if (Beat == 0)
        {
            Character.TeleportTo(FVector(6700,-1540,86),Character.GetActorRotation());
            Character.bHasLastLocation=false;
            Character.Interact();
            UE_LOG(LogTemp,Display,TEXT("CAL_STORY_TRAIL %d"), Character.Progress.Journal.Contains(TEXT("AldeiaConcluida")));
        }
        return;
    }
    const FScene& Scene = Scenes[SceneIndex];
    if (Beat == 0)
    {
        OpenReviewDialogue(Character,Scene.Resident,590.0f);
        UE_LOG(LogTemp,Display,TEXT("CAL_STORY_SCENE %s opened=%d"),*Scene.Resident.ToString(),Character.HasDialogue());
    }
    if (Beat == 28 || Beat == 31 || Beat == 61 || Beat == 64)
    {
        if (Character.HasDialogue() && !Character.IsChoosing()) { Character.TryResidentInteraction(); }
    }
    if (Beat == 89 && Character.IsChoosing())
    {
        Character.NextChoice();
        Character.TryResidentInteraction();
    }
    if ((Beat == 119 || Beat == 122) && Character.HasDialogue() && !Character.IsChoosing())
    {
        Character.TryResidentInteraction();
    }
    if (Beat == 133)
    {
        const bool bPassed = !Character.HasDialogue() &&
            (Scene.Acquired.IsNone() ? !Character.Progress.Journal.Contains(TEXT("MarcoRaspado")) :
                Character.Progress.Journal.Contains(Scene.Acquired));
        UE_LOG(LogTemp,Display,TEXT("CAL_STORY_SCENE_RESULT %d %d"),SceneIndex,bPassed);
        if (SceneIndex==UE_ARRAY_COUNT(Scenes)-1)
        {
            UE_LOG(LogTemp,Display,TEXT("CAL_STORY_TEST_FINAL %d"), bPassed && Character.SaveProgress(false));
        }
    }
}

void ACoastGameMode::VerifyStoryReload(ACoastCharacter& Character)
{
    const bool bPassed = Character.LoadProgress(false) &&
        Character.Progress.Journal.Contains(TEXT("AldeiaConcluida")) &&
        Character.Progress.Inventory.FindRef(TEXT("Tonico")) == 1 &&
        Character.Progress.Equipment.FindRef(TEXT("Arma")) == TEXT("EspadaDeFerro");
    UE_LOG(LogTemp,Display,TEXT("CAL_STORY_REOPEN %d"),bPassed);
    RequestEngineExit(TEXT("Phase 4 reload audit complete"));
}
