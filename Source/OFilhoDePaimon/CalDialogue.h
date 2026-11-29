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

    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FName Requires;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText AlternateFirst;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText AlternateSecond;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText ChoiceA;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText ReplyA;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText ChoiceB;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FText ReplyB;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FName OnComplete;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    FName OnAlternateComplete;
    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    TSoftObjectPtr<class UTexture2D> Portrait;
};
