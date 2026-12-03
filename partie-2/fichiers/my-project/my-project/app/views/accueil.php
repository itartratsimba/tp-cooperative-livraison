<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Accueil - E-commerce</title>
    <link rel="stylesheet" href="/css/styles.css">
</head>
<body>
    <header>
        <div class="container">
            <nav>
                <a href="/" class="logo">E-Varotra</a>
                <ul class="menu">
                    <li><a href="/">Accueil</a></li>
                </ul>
            </nav>
        </div>
    </header>

    <main>
        <h1>Bienvenue sur notre boutique</h1>

        <section class="product-list">
            <?php foreach ($produits as $produit): ?>
                <article class="product-card">
                    <a href="/produit/<?= $produit['id'] ?>">
                        <img
                            src="/images/<?= htmlspecialchars($produit['image'], ENT_QUOTES, 'UTF-8') ?>"
                            alt="<?= htmlspecialchars($produit['nom'], ENT_QUOTES, 'UTF-8') ?>"
                        >
                        <h2><?= htmlspecialchars($produit['nom'], ENT_QUOTES, 'UTF-8') ?></h2>
                        <p>
                            Prix : <?= number_format($produit['prix'], 0, ',', ' ') ?> Ar
                        </p>
                    </a>
                </article>
            <?php endforeach; ?>
        </section>
    </main>

    <footer>
        <p>&copy; 2025 E-Varotra</p>
    </footer>
</body>
</html>