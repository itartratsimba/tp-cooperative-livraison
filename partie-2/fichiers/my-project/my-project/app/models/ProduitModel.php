<?php

namespace app\models;

class ProduitModel
{
    private array $produits = [
        [
            'id' => 1,
            'nom' => 'Produit 1',
            'prix' => 160000,
            'image' => '1.jpg',
            'description' => 'Description détaillée du produit 1.'
        ],
        [
            'id' => 2,
            'nom' => 'Produit 2',
            'prix' => 120000,
            'image' => '2.jpg',
            'description' => 'Description détaillée du produit 2.'
        ],
        [
            'id' => 3,
            'nom' => 'Produit 3',
            'prix' => 90000,
            'image' => '3.jpg',
            'description' => 'Description détaillée du produit 3.'
        ]
    ];

    public function getProduits(): array
    {
        return $this->produits;
    }

    public function getProduit(int $id): ?array
    {
        foreach ($this->produits as $produit) {
            if ($produit['id'] === $id) {
                return $produit;
            }
        }

        return null;
    }
}