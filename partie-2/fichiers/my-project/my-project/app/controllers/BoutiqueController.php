<?php

namespace app\controllers;

use app\models\ProduitModel;
use flight\Engine;

class BoutiqueController
{
    private Engine $app;

    public function __construct(Engine $app)
    {
        $this->app = $app;
    }

    public function accueil(): void
    {
        $produitModel = new ProduitModel();
        $produits = $produitModel->getProduits();

        $this->app->render('accueil', [
            'produits' => $produits
        ]);
    }

    public function detail(string $id): void
    {
        $produitModel = new ProduitModel();
        $produit = $produitModel->getProduit((int) $id);

        if ($produit === null) {
            $this->app->halt(404, 'Produit introuvable');
        }

        $this->app->render('produit', [
            'produit' => $produit
        ]);
    }
}