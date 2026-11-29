#include "CalHud.h"

#include "CoastCharacter.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "GameFramework/PlayerController.h"

void ACalHud::DrawHUD()
{
    Super::DrawHUD();
    const ACoastCharacter* Character = Cast<ACoastCharacter>(GetOwningPawn());
    const APlayerController* Controller = GetOwningPlayerController();
    if (Controller && Character && Controller->GetViewTarget() != Character)
    {
        return;
    }
    if (Canvas && Character && Character->HasDialogue())
    {
        UFont* Font = GEngine->GetLargeFont();
        const float W = Canvas->ClipX;
        const float H = Canvas->ClipY;
        const float Left = FMath::Max(24.0f,W*.14f);
        const float Width = W-Left*2.0f;
        const float Top = H-FMath::Clamp(H*.31f,142.0f,208.0f)-22.0f;
        const float Height = H-Top-22.0f;
        DrawRect(FLinearColor(.016f,.021f,.028f,.93f),Left,Top,Width,Height);
        const FLinearColor Bronze(.49f,.34f,.16f,1.0f);
        DrawRect(Bronze,Left,Top,Width,2.0f);
        DrawRect(Bronze,Left,Top+Height-2.0f,Width,2.0f);
        DrawText(Character->GetDialogueSpeaker().ToString(), FLinearColor(.96f,.77f,.44f),Left+22,Top+9,Font,1.18f);
        DrawText(Character->GetDialogueOccupation().ToString(),FLinearColor(.65f,.58f,.48f),Left+22,Top+38,Font,.80f);
        const FString Text = Character->GetDialogueLine();
        TArray<FString> Words;
        Text.ParseIntoArrayWS(Words);
        TArray<FString> Lines;
        FString Line;
        for (const FString& Word : Words)
        {
            const FString Next = Line.IsEmpty() ? Word : Line + TEXT(" ") + Word;
            float PixelWidth, PixelHeight;
            GetTextSize(Next,PixelWidth,PixelHeight,Font);
            if (PixelWidth > Width-48.0f && !Line.IsEmpty())
            {
                Lines.Add(Line);
                Line = Word;
            }
            else
            {
                Line = Next;
            }
        }
        Lines.Add(Line);
        int32 Visible = Character->GetDialogueVisibleCharacters();
        float Y = Top+62;
        for (const FString& Row : Lines)
        {
            DrawText(Row.Left(FMath::Max(0,Visible)),FLinearColor(.94f,.87f,.75f),Left+22,Y,Font);
            Visible -= Row.Len()+1;
            Y += 23.0f;
        }
        DrawText(TEXT("E / A   Avançar      Esc / B   Fechar"), FLinearColor(.68f,.59f,.44f),Left+22,Top+Height-24,Font,.82f);
        return;
    }
    const FString Prompt = Character ? Character->GetVillagePrompt().ToString() : FString();
    if (!Canvas || Prompt.IsEmpty())
    {
        return;
    }

    UFont* Font = GEngine->GetLargeFont();
    float Width, Height;
    GetTextSize(Prompt, Width, Height, Font);
    const FVector2D Anchor((Canvas->ClipX - Width) * .5f, Canvas->ClipY - Height - 44.0f);
    DrawRect(FLinearColor(.023f,.027f,.034f,.88f), Anchor.X - 16, Anchor.Y - 7, Width + 32, Height + 14);
    DrawText(Prompt, FLinearColor(.99f,.88f,.70f), Anchor.X, Anchor.Y, Font);
}
