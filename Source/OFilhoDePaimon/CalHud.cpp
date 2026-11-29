#include "CalHud.h"
#include "CalTacticalTrial.h"
#include "CoastCharacter.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/Texture2D.h"
#include "GameFramework/PlayerController.h"

namespace
{
const FLinearColor Parchment(.94f,.86f,.73f);
const FLinearColor Bronze(.49f,.34f,.16f);
const FLinearColor Gold(.96f,.76f,.42f);
const FLinearColor Ink(.024f,.017f,.021f,.96f);
}

void ACalHud::DrawHUD()
{
    Super::DrawHUD();
    const ACoastCharacter* Character = Cast<ACoastCharacter>(GetOwningPawn());
    const APlayerController* Controller = GetOwningPlayerController();
    if (!Canvas || !Character || (Controller && Controller->GetViewTarget() != Character))
    {
        return;
    }

    UFont* Font = GEngine->GetLargeFont();
    const float W = Canvas->ClipX;
    const float H = Canvas->ClipY;
    const auto Panel = [&](float X, float Y, float Width, float Height)
    {
        DrawRect(Ink,X,Y,Width,Height);
        DrawRect(Bronze,X,Y,Width,1.5f);
        DrawRect(Bronze,X,Y+Height-1.5f,Width,1.5f);
        DrawRect(Bronze,X,Y,1.5f,Height);
        DrawRect(Bronze,X+Width-1.5f,Y,1.5f,Height);
    };
    const auto Options = [&](const TArray<FText>& Items, int32 Selected, const TCHAR* Prefix, float X, float Y, float Width)
    {
        for (int32 Index=0; Index<Items.Num(); ++Index)
        {
            if (Selected == Index)
            {
                DrawRect(FLinearColor(.19f,.077f,.065f,.95f),X,Y,Width,31.0f);
                DrawRect(Gold,X,Y,2.0f,31.0f);
            }
            DrawText(Items[Index].ToString(),Selected == Index ? Gold : Parchment,X+13,Y+5,Font,.94f);
            AddHitBox(FVector2D(X,Y),FVector2D(Width,31),FName(*FString::Printf(TEXT("%s%d"),Prefix,Index)),true);
            Y+=33.0f;
        }
    };
    const auto DrawWrapped = [&](const FString& Text, int32 Visible, float X, float Y, float Width)
    {
        TArray<FString> Words;
        Text.ParseIntoArrayWS(Words);
        FString Line;
        for (const FString& Word : Words)
        {
            const FString Next = Line.IsEmpty() ? Word : Line + TEXT(" ") + Word;
            float TestWidth, TestHeight;
            GetTextSize(Next,TestWidth,TestHeight,Font);
            if (TestWidth > Width && !Line.IsEmpty())
            {
                DrawText(Line.Left(FMath::Max(0,Visible)),Parchment,X,Y,Font);
                Visible -= Line.Len()+1;
                Y += 22.0f;
                Line = Word;
            }
            else { Line = Next; }
        }
        DrawText(Line.Left(FMath::Max(0,Visible)),Parchment,X,Y,Font);
    };

    if (const ACalTacticalTrial* Trial=Character->GetTacticalTrial())
    {
        Panel(25,21,FMath::Min(W-50,720.f),74);
        const FString Status=Trial->GetStatus();
        const int32 Separator=Status.Find(TEXT("\n"));
        DrawText(Status.Left(Separator),Gold,42,31,Font,1.04f);
        DrawText(Status.Mid(Separator+1),Parchment,42,57,Font,.85f);
        const TArray<FText> Commands=Trial->GetCommands();
        if (!Commands.IsEmpty())
        {
            Panel(23,108,235,284);
            Options(Commands,Trial->GetMenuIndex(),TEXT("Battle"),33,117,216);
        }
        Panel(24,H-66,W-48,44);
        DrawText(Trial->GetNotice(),Parchment,41,H-55,Font,.9f);
        return;
    }
    if (Character->HasMenu())
    {
        const float Width = FMath::Min(520.0f,W*.8f);
        const float Left = (W-Width)*.5f;
        const float Top = FMath::Max(10.0f,(H-390.0f)*.5f);
        DrawRect(FLinearColor(.017f,.012f,.020f,.63f),0,0,W,H);
        Panel(Left,Top,Width,390);
        DrawText(Character->GetMenuTitle().ToString(),Gold,Left+32,Top+30,Font,1.65f);
        DrawText(TEXT("O SILÊNCIO DOS SETE"),Parchment,Left+32,Top+69,Font,.83f);
        const FString Journal = Character->GetJournalSummary().ToString();
        if (!Journal.IsEmpty()) { DrawWrapped(Journal,Journal.Len(),Left+32,Top+161,Width-64); }
        Options(Character->GetMenuItems(),Character->GetMenuIndex(),TEXT("Menu"),Left+29,Top+108,Width-58);
        DrawText(Character->GetNotice().ToString(),Gold,Left+32,Top+320,Font,.83f);
        DrawText(TEXT("↑ ↓  Selecionar     E / A  Confirmar     Esc / B  Voltar"),Parchment,Left+32,Top+350,Font,.80f);
        return;
    }

    if (Character->HasDialogue())
    {
        const float Left = FMath::Max(24.0f,W*.12f);
        const float Width = W-Left*2.0f;
        const bool bChoosing = Character->IsChoosing();
        const float Height = bChoosing ? 244.0f : 169.0f;
        const float Top = H-Height-23.0f;
        Panel(Left,Top,Width,Height);
        float TextLeft=Left+23;
        if (UTexture2D* Portrait = Character->GetDialoguePortrait())
        {
            DrawTexture(Portrait,TextLeft,Top+21,68,68,0,0,1,1);
            TextLeft += 83;
        }
        DrawText(Character->GetDialogueSpeaker().ToString(),Gold,TextLeft,Top+13,Font,1.23f);
        DrawText(Character->GetDialogueOccupation().ToString(),Parchment,TextLeft,Top+41,Font,.77f);
        DrawWrapped(Character->GetDialogueLine(),Character->GetDialogueVisibleCharacters(),TextLeft,Top+68,Left+Width-TextLeft-21);
        if (bChoosing)
        {
            Options(Character->GetChoices(),Character->GetChoiceIndex(),TEXT("Choice"),TextLeft,Top+135,Left+Width-TextLeft-22);
        }
        const bool bRevealed = Character->GetDialogueVisibleCharacters() == Character->GetDialogueLine().Len();
        if (bRevealed && !bChoosing) { DrawText(TEXT("▼"),Gold,Left+Width-32,Top+Height-32,Font,.88f); }
        DrawText(bChoosing ? TEXT("↑ ↓  Escolher    E / A  Confirmar    Esc / B  Sair") : TEXT("E / A  Avançar    Esc / B  Sair"),
            Parchment,TextLeft,Top+Height-24,Font,.78f);
        return;
    }

    const FString Objective = Character->GetStoryObjective().ToString();
    if (!Objective.IsEmpty())
    {
        float Width, Height;
        GetTextSize(Objective,Width,Height,Font);
        Panel(30,24,Width+34,Height+27);
        DrawText(Objective,Parchment,46,36,Font,.96f);
    }
    const FString Prompt = Character->GetVillagePrompt().ToString();
    if (!Prompt.IsEmpty())
    {
        float Width, Height;
        GetTextSize(Prompt,Width,Height,Font);
        const FVector2D Anchor((W-Width)*.5f,H-Height-44.0f);
        Panel(Anchor.X-16,Anchor.Y-7,Width+32,Height+14);
        DrawText(Prompt,Parchment,Anchor.X,Anchor.Y,Font);
    }
}

void ACalHud::NotifyHitBoxClick(FName BoxName)
{
    Super::NotifyHitBoxClick(BoxName);
    if (ACoastCharacter* Character = Cast<ACoastCharacter>(GetOwningPawn()))
    {
        const FString Name = BoxName.ToString();
        if (Name.StartsWith(TEXT("Menu"))) { Character->ActivateMenuItem(FCString::Atoi(*Name.Mid(4))); }
        if (Name.StartsWith(TEXT("Battle")))
        {
            if (ACalTacticalTrial* Trial=Character->GetTacticalTrial()) { Trial->SelectCommand(FCString::Atoi(*Name.Mid(6))); }
        }
        if (Name.StartsWith(TEXT("Choice"))) { Character->SelectChoice(FCString::Atoi(*Name.Mid(6))); }
    }
}
