<?php
// Registers the MongoDB driver. index.php loads every plugins-enabled/*.php
// before creating Adminer's plugins, which picks up the drivers added meanwhile.
require_once 'plugins/drivers/mongo.php';

// index.php expects each file to return a plugin object.
return new class {};
