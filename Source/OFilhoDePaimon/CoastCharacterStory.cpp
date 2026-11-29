#include "CoastCharacter.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/CommandLine.h"
#include "Misc/ConfigCacheIni.h"
#include "Misc/Parse.h"
#include "InputMappingContext.h"

namespace
{
FString ProgressProfile()
{
    if (!FParse::Param(FCommandLine::Get(), TEXT("CalStoryTest")) &&
        !FParse::Param(FCommandLine::Get(), TEXT("CalStoryReload"))) { return TEXT("Player"); }
    FString Profile;
    FParse::Value(FCommandLine::Get(),TEXT("CalAuditProfile="),Profile);
    return !Profile.IsEmpty() && Profile.Len() <= 24 && Profile.IsNumeric() ? TEXT("Audit") + Profile : TEXT("Audit");
}

const FKey RunKeys[] = {EKeys::Gamepad_LeftShoulder, EKeys::Gamepad_LeftThumbstick, EKeys::Gamepad_FaceButton_Left};
}

bool ACoastCharacter::SaveProgress(bool bNotify)
{
    if (!bVillageEnabled || HasDialogue() || TacticalTrial)
    {
        return false;
    }

    UCalProgressSave* Save = NewObject<UCalProgressSave>();
    Save->Map = FName(*UGameplayStatics::GetCurrentLevelName(this));
    Save->Position = GetActorLocation();
    Save->bInsideTavern = bInsideTavern;
    Save->CameraSensitivity = OrbitSensitivity;
    Save->RunButton = RunButton;
    Save->Progress = Progress;
    const bool bSaved = Save->Write(ProgressProfile());
    UE_LOG(LogTemp, Display, TEXT("CAL_STORY_SAVE %d %s"), Save->Revision, bSaved ? TEXT("yes") : TEXT("no"));
    if (bNotify)
    {
        FlavorText = bSaved ? NSLOCTEXT("CalStory","Saved","Progresso salvo")
            : NSLOCTEXT("CalStory","SaveFailed","O progresso não pôde ser salvo");
        FlavorUntil = GetWorld()->GetTimeSeconds() + 3.0;
    }
    return bSaved;
}

bool ACoastCharacter::LoadProgress(bool bNotify)
{
    if (!bVillageEnabled || HasDialogue() || TacticalTrial)
    {
        return false;
    }

    const UCalProgressSave* Save = UCalProgressSave::ReadLatest(FName(*UGameplayStatics::GetCurrentLevelName(this)), ProgressProfile());
    const bool bLoaded = Save && TeleportTo(Save->Position, GetActorRotation());
    if (bLoaded)
    {
        Progress = Save->Progress;
        bInsideTavern = Save->bInsideTavern;
        OrbitSensitivity = FMath::Clamp(Save->CameraSensitivity, .35f, 2.5f);
        RunButton = FMath::Clamp(Save->RunButton, 0, 2);
        ApplyRunBinding();
        StopRun();
        GetCharacterMovement()->StopMovementImmediately();
        bHasLastLocation = false;
        if (bInsideTavern) { ConfigureRoomCamera(); }
        else { ConfigureHarborCamera(); }
        UE_LOG(LogTemp, Display, TEXT("CAL_STORY_LOAD %d journal=%d"), Save->Revision, Progress.Journal.Num());
    }
    if (bNotify)
    {
        FlavorText = bLoaded ? NSLOCTEXT("CalStory","Loaded","Progresso recuperado")
            : NSLOCTEXT("CalStory","LoadFailed","Nenhum salvamento válido neste mapa");
        FlavorUntil = GetWorld()->GetTimeSeconds() + 3.0;
    }
    return bLoaded;
}

FText ACoastCharacter::GetStoryObjective() const
{
    if (!bVillageEnabled || Progress.Journal.Contains(TEXT("AldeiaConcluida"))) { return FText::GetEmpty(); }
    if (Progress.Journal.Contains(TEXT("TrilhaMarcada"))) { return NSLOCTEXT("CalStory","Trail","Vá à saída da aldeia e procure o poste partido."); }
    if (Progress.Journal.Contains(TEXT("MarcoRaspado"))) { return NSLOCTEXT("CalStory","Return","Volte a falar com Ivo."); }
    if (Progress.Journal.Contains(TEXT("RelatoDoMar"))) { return NSLOCTEXT("CalStory","Ask","Pergunte a Elias, na capela, sobre a marca do mar."); }
    if (Progress.Journal.Contains(TEXT("AcordoDoCais"))) { return NSLOCTEXT("CalStory","Port","Encontre Amaro no cais pesqueiro."); }
    return NSLOCTEXT("CalStory","Ivo","Converse com Ivo no Beco da Cal.");
}

void ACoastCharacter::ApplyRunBinding()
{
    if (!InputContext || !RunAction) { return; }
    for (const FKey& Key : RunKeys) { InputContext->UnmapKey(RunAction, Key); }
    InputContext->MapKey(RunAction, RunKeys[FMath::Clamp(RunButton, 0, 2)]);
}

void ACoastCharacter::CycleRunBinding()
{
    RunButton = (RunButton+1) % UE_ARRAY_COUNT(RunKeys);
    StopRun();
    ApplyRunBinding();
    GConfig->SetInt(TEXT("Cal.Controls"), TEXT("RunButton"), RunButton, GGameUserSettingsIni);
    GConfig->Flush(false, GGameUserSettingsIni);
    const FText Names[] = {NSLOCTEXT("Cal","RunLB","LB"),NSLOCTEXT("Cal","RunLS","Analógico esquerdo"),NSLOCTEXT("Cal","RunX","X")};
    FlavorText = FText::Format(NSLOCTEXT("Cal","RunMapping","Corrida no controle · {0}"), Names[RunButton]);
    FlavorUntil = GetWorld()->GetTimeSeconds() + 3.0;
}

bool ACoastCharacter::IsChoosing() const
{
    return HasDialogue() && !bChoiceConfirmed && !Choices.IsEmpty() && DialoguePage == Dialogue.Num()-1 &&
        GetDialogueVisibleCharacters() >= GetDialogueLine().Len();
}

void ACoastCharacter::SelectChoice(int32 Index)
{
    if (!IsChoosing() || !Choices.IsValidIndex(Index)) { return; }
    ChoiceIndex = Index;
    bChoiceConfirmed = true;
    UE_LOG(LogTemp, Display, TEXT("CAL_STORY_CHOICE %d"), Index);
    const FText& Reply = Replies[Index];
    if (Reply.IsEmpty()) { FinishDialogue(); return; }
    Dialogue.Add(Reply);
    ++DialoguePage;
    DialogueSince = GetWorld()->GetTimeSeconds();
}

void ACoastCharacter::NextChoice()
{
    if (HasMenu()) { ChangeMenuCursor(1); }
    else if (IsChoosing()) { ChoiceIndex = (ChoiceIndex + 1) % Choices.Num(); }
}

void ACoastCharacter::PreviousChoice()
{
    if (HasMenu()) { ChangeMenuCursor(-1); }
    else if (IsChoosing()) { ChoiceIndex = (ChoiceIndex + Choices.Num() - 1) % Choices.Num(); }
}

void ACoastCharacter::FinishDialogue()
{
    const FName Entry = PendingJournalEntry;
    CloseDialogue();
    RecordStoryEvent(Entry);
}

bool ACoastCharacter::IsNearTrail() const
{
    return bVillageEnabled && !bInsideTavern && Progress.Journal.Contains(TEXT("TrilhaMarcada")) &&
        !Progress.Journal.Contains(TEXT("AldeiaConcluida")) &&
        FVector::DistSquared(GetActorLocation(), FVector(6700,-1540,86)) < FMath::Square(165.0);
}

void ACoastCharacter::RecordStoryEvent(FName Entry)
{
    if (!Entry.IsNone() && !Progress.Journal.Contains(Entry))
    {
        Progress.Journal.Add(Entry);
        UE_LOG(LogTemp, Display, TEXT("CAL_STORY_EVENT %s"), *Entry.ToString());
        SaveProgress(false);
        FlavorText = NSLOCTEXT("CalStory","Journal","Diário atualizado");
        FlavorUntil = GetWorld()->GetTimeSeconds() + 3.0;
    }
}
