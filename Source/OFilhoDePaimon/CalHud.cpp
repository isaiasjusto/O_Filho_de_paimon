#include "CalHud.h"

#include "CoastCharacter.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"

void ACalHud::DrawHUD()
{
    Super::DrawHUD();
    const ACoastCharacter* Character = Cast<ACoastCharacter>(GetOwningPawn());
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
