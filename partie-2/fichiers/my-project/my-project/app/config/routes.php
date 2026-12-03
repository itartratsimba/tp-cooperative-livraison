<?php

use app\controllers\BoutiqueController;
use app\middlewares\SecurityHeadersMiddleware;
use flight\net\Router;

/** @var Router $router */

$router->group('', function (Router $router) {
    $router->get('/', [BoutiqueController::class, 'accueil']);
    $router->get('/produit/@id:[0-9]+', [BoutiqueController::class, 'detail']);
}, [SecurityHeadersMiddleware::class]);