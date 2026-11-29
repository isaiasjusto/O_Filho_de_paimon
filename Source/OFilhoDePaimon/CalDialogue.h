#pragma once

#include "Engine/DataTable.h"
#include "CalDialogue.generated.h"

USTRUCT(BlueprintType)
struct FCalDialogue : public FTableRowBase
{
    GENERATED_BODY()
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText Speaker;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText Occupation;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText First;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText Second;
};
