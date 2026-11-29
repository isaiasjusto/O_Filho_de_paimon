#include "CoastCharacter.h"

#include "CalDialogue.h"
#include "Engine/Texture2D.h"
#include "CalResident.h"
#include "CoastGameMode.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "Misc/ConfigCacheIni.h"

void ACoastCharacter::SetOrbitPreset(float Pitch, float Yaw, float Arm)
{
    OrbitTarget = FRotator(Pitch, Yaw, 0);
    OrbitArmTarget = Arm;
    CameraBoom->SetWorldRotation(OrbitTarget);
    CameraBoom->TargetArmLength = Arm;
}

void ACoastCharacter::UpdateOrbit(float DeltaSeconds)
{
    if (!bVillageEnabled)
    {
        return;
    }
    CameraBoom->SetWorldRotation(FMath::RInterpTo(CameraBoom->GetComponentRotation(), OrbitTarget, DeltaSeconds, 19.0f));
    CameraBoom->TargetArmLength = FMath::FInterpTo(CameraBoom->TargetArmLength, OrbitArmTarget * (HasDialogue() ? .82f : 1.0f), DeltaSeconds, 8.0f);
}

void ACoastCharacter::ApplyOrbitInput(FVector2D Axis, float DeltaSeconds, bool bMouse)
{
    if (!bVillageEnabled || HasDialogue() || HasMenu())
    {
        return;
    }
    const float Degrees = OrbitSensitivity * (bMouse ? .29f : 142.0f * DeltaSeconds);
    OrbitTarget.Yaw = FRotator::NormalizeAxis(OrbitTarget.Yaw + Axis.X * Degrees);
    OrbitTarget.Pitch = FMath::Clamp(OrbitTarget.Pitch + Axis.Y * Degrees, -62.0, -9.0);
}

float ACoastCharacter::GetOrbitYaw() const { return CameraBoom->GetComponentRotation().Yaw; }
bool ACoastCharacter::HasCameraObstruction() const { return CameraBoom->IsCollisionFixApplied(); }

void ACoastCharacter::MouseOrbit(const FInputActionValue& Value)
{
    if (bMouseOrbit)
    {
        ApplyOrbitInput(Value.Get<FVector2D>(), 0, true);
    }
}

void ACoastCharacter::StickOrbit(const FInputActionValue& Value)
{
    ApplyOrbitInput(Value.Get<FVector2D>(), GetWorld()->GetDeltaSeconds(), false);
}

void ACoastCharacter::OrbitZoom(const FInputActionValue& Value)
{
    OrbitArmTarget = FMath::Clamp(OrbitArmTarget - Value.Get<float>() * 93.0f, 265.0f, 1640.0f);
}

void ACoastCharacter::ResetOrbit()
{
    OrbitTarget = FRotator(bInsideTavern ? -31.0 : -18.0,
        bHasTravelHeading ? TravelHeading.Rotation().Yaw : bInsideTavern ? 106.0 : 70.0, 0);
    OrbitArmTarget = bInsideTavern ? 929.0f : 1130.0f;
}

void ACoastCharacter::IncreaseSensitivity() { ChangeSensitivity(.15f); }
void ACoastCharacter::DecreaseSensitivity() { ChangeSensitivity(-.15f); }

void ACoastCharacter::ChangeSensitivity(float Delta)
{
    if (!bVillageEnabled)
    {
        return;
    }
    OrbitSensitivity = FMath::Clamp(OrbitSensitivity + Delta, .35f, 2.5f);
    GConfig->SetFloat(TEXT("Cal.Camera"), TEXT("Sensitivity"), OrbitSensitivity, GGameUserSettingsIni);
    GConfig->Flush(false, GGameUserSettingsIni);
    FlavorText = FText::Format(NSLOCTEXT("Cal", "Sensitivity", "Sensibilidade da câmera · {0}%"),
        FText::AsNumber(FMath::RoundToInt(OrbitSensitivity*100)));
    FlavorUntil = GetWorld()->GetTimeSeconds() + 2.0;
}

ACalResident* ACoastCharacter::NearbyResident() const
{
    if (!ResidentDialogues)
    {
        return nullptr;
    }
    const FVector Here = GetActorLocation();
    const AActor* Marker = NearbyVillageMarker();
    double BestSquare = Marker ? FMath::Min(FMath::Square(168.0),FVector::DistSquared2D(Here,Marker->GetActorLocation()))
        : FMath::Square(168.0);
    ACalResident* Best = nullptr;
    FCollisionQueryParams Query(SCENE_QUERY_STAT(CalConversation),false,this);
    for (TActorIterator<ACalResident> It(GetWorld()); It; ++It)
    {
        ACalResident* Resident = *It;
        const FVector At = Resident->GetActorLocation();
        const double Distance = FVector::DistSquared2D(Here,At);
        if (Distance >= BestSquare || FMath::Abs(At.Z-Here.Z)>125 ||
            !ResidentDialogues->FindRow<FCalDialogue>(Resident->GetDialogueId(),TEXT("Conversation"),false))
        {
            continue;
        }
        if (!GetWorld()->LineTraceTestByChannel(Here + FVector(0,0,12), At + FVector(0,0,86), ECC_Visibility, Query))
        {
            BestSquare = Distance;
            Best = Resident;
        }
    }
    return Best;
}

bool ACoastCharacter::TryResidentInteraction()
{
    if (HasDialogue())
    {
        if (GetDialogueVisibleCharacters() < GetDialogueLine().Len())
        {
            DialogueSince -= 60;
        }
        else if (IsChoosing())
        {
            SelectChoice(ChoiceIndex);
        }
        else if (++DialoguePage >= Dialogue.Num())
        {
            FinishDialogue();
        }
        else
        {
            DialogueSince = GetWorld()->GetTimeSeconds();
        }
        return true;
    }

    ACalResident* Resident = NearbyResident();
    if (!Resident)
    {
        return false;
    }
    const FCalDialogue* Row = ResidentDialogues->FindRow<FCalDialogue>(Resident->GetDialogueId(), TEXT("Conversation"), false);
    if (!Row || Row->First.IsEmpty())
    {
        return false;
    }
    const bool bAlternate = !Row->Requires.IsNone() && Progress.Journal.Contains(Row->Requires) && !Row->AlternateFirst.IsEmpty();
    Dialogue = {bAlternate ? Row->AlternateFirst : Row->First};
    const FText& Second = bAlternate ? Row->AlternateSecond : Row->Second;
    if (!Second.IsEmpty()) { Dialogue.Add(Second); }

    const bool bOffersChoices = Row->Requires.IsNone() || bAlternate;
    if (bOffersChoices && !Row->ChoiceA.IsEmpty())
    {
        Choices.Add(Row->ChoiceA);
        Replies.Add(Row->ReplyA);
    }
    if (bOffersChoices && !Row->ChoiceB.IsEmpty())
    {
        Choices.Add(Row->ChoiceB);
        Replies.Add(Row->ReplyB);
    }
    PendingJournalEntry = bAlternate ? Row->OnAlternateComplete : Row->OnComplete;
    SetMenuCursorVisible();
    DialoguePortrait = Row->Portrait.LoadSynchronous();
    DialoguePage = 0;
    DialogueSince = GetWorld()->GetTimeSeconds();
    DialogueSpeaker = Row->Speaker;
    DialogueOccupation = Row->Occupation;
    TalkingResident = Resident;
    const FVector TowardResident = (Resident->GetActorLocation()-GetActorLocation()).GetSafeNormal2D();
    if (!TowardResident.IsNearlyZero()) { TravelHeading=TowardResident; bHasTravelHeading=true; }
    Resident->SetConversing(true);
    GetCharacterMovement()->StopMovementImmediately();
    ConsumeMovementInputVector();
    UE_LOG(LogTemp,Display,TEXT("CAL_TALK_OPEN %s"),*Resident->GetDialogueId().ToString());
    return true;
}

FString ACoastCharacter::GetDialogueLine() const
{
    return HasDialogue() ? Dialogue[DialoguePage].ToString() : FString();
}

int32 ACoastCharacter::GetDialogueVisibleCharacters() const
{
    return FMath::Clamp(FMath::FloorToInt((GetWorld()->GetTimeSeconds()-DialogueSince)*47.0),
        0, GetDialogueLine().Len());
}

void ACoastCharacter::CloseDialogue()
{
    if (ACalResident* Resident = TalkingResident.Get())
    {
        Resident->SetConversing(false);
        UE_LOG(LogTemp,Display,TEXT("CAL_TALK_CLOSED %s"),*Resident->GetDialogueId().ToString());
    }
    TalkingResident.Reset();
    Dialogue.Reset();
    Choices.Reset();
    Replies.Reset();
    DialoguePortrait = nullptr;
    PendingJournalEntry = NAME_None;
    DialoguePage = 0;
    ChoiceIndex = 0;
    bChoiceConfirmed = false;
    SetMenuCursorVisible();
}

void ACoastCharacter::SetFootstepSounds(USoundBase* Stone, USoundBase* Wood)
{
    StoneStep = Stone;
    WoodStep = Wood;
}

void ACoastCharacter::CycleLighting()
{
    if (bVillageEnabled)
    {
        if (ACoastGameMode* Mode = GetWorld()->GetAuthGameMode<ACoastGameMode>())
        {
            FlavorText = Mode->CycleVillageLighting();
            FlavorUntil = GetWorld()->GetTimeSeconds() + 2.5;
        }
    }
}
