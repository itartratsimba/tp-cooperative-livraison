<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= htmlspecialchars($produit['nom'], ENT_QUOTES, 'UTF-8') ?> - E-commerce</title>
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
        <section class="product-detail">
            <img
                src="/images/<?= htmlspecialchars($produit['image'], ENT_QUOTES, 'UTF-8') ?>"
                width="300"
                alt="<?= htmlspecialchars($produit['nom'], ENT_QUOTES, 'UTF-8') ?>"
            >

            <div class="info">
                <h1><?= htmlspecialchars($produit['nom'], ENT_QUOTES, 'UTF-8') ?></h1>
                <p><?= htmlspecialchars($produit['description'], ENT_QUOTES, 'UTF-8') ?></p>
                <p>
                    <strong>Prix :</strong>
                    <?= number_format($produit['prix'], 0, ',', ' ') ?> Ar
                </p>
            </div>
        </section>
    </main>

    <footer>
        <p>&copy; 2025 E-Varotra</p>
    </footer>
</body>
</html>