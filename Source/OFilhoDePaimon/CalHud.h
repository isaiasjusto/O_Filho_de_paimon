#pragma once

#include "GameFramework/HUD.h"
#include "CalHud.generated.h"

UCLASS()
class OFILHODEPAIMON_API ACalHud : public AHUD
{
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
    virtual void NotifyHitBoxClick(FName BoxName) override;
};
