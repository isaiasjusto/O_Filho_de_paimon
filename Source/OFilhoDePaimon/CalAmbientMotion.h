#pragma once

#include "GameFramework/Actor.h"
#include "CalAmbientMotion.generated.h"

class UInstancedStaticMeshComponent;
class UMaterialInterface;
class UStaticMesh;

UCLASS()
class ACalAmbientMotion : public AActor
{
    GENERATED_BODY()
public:
    ACalAmbientMotion();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;
private:
    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UInstancedStaticMeshComponent> Figures;
    UPROPERTY(EditInstanceOnly, Category="Beco")
    TObjectPtr<UStaticMesh> FigureMesh;
    UPROPERTY(EditInstanceOnly, Category="Beco")
    TObjectPtr<UMaterialInterface> FigureMaterial;
    UPROPERTY(EditInstanceOnly, Category="Beco")
    bool bHearth = false;
    double Elapsed = 0.0;
};
