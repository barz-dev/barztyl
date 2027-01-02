 






DROP TABLE IF EXISTS `activity_log_subjects`;


CREATE TABLE `activity_log_subjects` (
  `id` integer NOT NULL,
  `activity_log_id` integer NOT NULL,
  `subject_type` varchar NOT NULL,
  `subject_id` integer NOT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `activity_log_subjects_activity_log_id_foreign` FOREIGN KEY (`activity_log_id`) REFERENCES `activity_logs` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `activity_logs`;


CREATE TABLE `activity_logs` (
  `id` integer NOT NULL,
  `batch` char DEFAULT NULL,
  `event` varchar NOT NULL,
  `ip` varchar NOT NULL,
  `description` text DEFAULT NULL,
  `actor_type` varchar DEFAULT NULL,
  `actor_id` integer DEFAULT NULL,
  `api_key_id` integer DEFAULT NULL,
  `properties` text NOT NULL,
  `timestamp` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `allocations`;


CREATE TABLE `allocations` (
  `id` integer NOT NULL,
  `node_id` integer NOT NULL,
  `ip` varchar NOT NULL,
  `ip_alias` text DEFAULT NULL,
  `port` integer NOT NULL,
  `server_id` integer DEFAULT NULL,
  `notes` varchar DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `allocations_node_id_foreign` FOREIGN KEY (`node_id`) REFERENCES `nodes` (`id`) ON DELETE CASCADE,
  CONSTRAINT `allocations_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE SET NULL
);

DROP TABLE IF EXISTS `api_keys`;


CREATE TABLE `api_keys` (
  `id` integer NOT NULL,
  `user_id` integer NOT NULL,
  `key_type` integer NOT NULL DEFAULT 0,
  `identifier` char DEFAULT NULL,
  `token` text NOT NULL,
  `allowed_ips` text DEFAULT NULL,
  `memo` text DEFAULT NULL,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `r_servers` integer NOT NULL DEFAULT 0,
  `r_nodes` integer NOT NULL DEFAULT 0,
  `r_allocations` integer NOT NULL DEFAULT 0,
  `r_users` integer NOT NULL DEFAULT 0,
  `r_locations` integer NOT NULL DEFAULT 0,
  `r_nests` integer NOT NULL DEFAULT 0,
  `r_eggs` integer NOT NULL DEFAULT 0,
  `r_database_hosts` integer NOT NULL DEFAULT 0,
  `r_server_databases` integer NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  CONSTRAINT `api_keys_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `api_logs`;


CREATE TABLE `api_logs` (
  `id` integer NOT NULL,
  `authorized` integer NOT NULL,
  `error` text DEFAULT NULL,
  `key` char DEFAULT NULL,
  `method` char NOT NULL,
  `route` text NOT NULL,
  `content` text DEFAULT NULL,
  `user_agent` text NOT NULL,
  `request_ip` varchar NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
);

DROP TABLE IF EXISTS `audit_logs`;


CREATE TABLE `audit_logs` (
  `id` integer NOT NULL,
  `uuid` char NOT NULL,
  `is_system` integer NOT NULL DEFAULT 0,
  `user_id` integer DEFAULT NULL,
  `server_id` integer DEFAULT NULL,
  `action` varchar NOT NULL,
  `subaction` varchar DEFAULT NULL,
  `device` text NOT NULL,
  `metadata` text NOT NULL,
  `created_at` timestamp NOT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `audit_logs_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE,
  CONSTRAINT `audit_logs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
);

DROP TABLE IF EXISTS `backups`;


CREATE TABLE `backups` (
  `id` integer NOT NULL,
  `server_id` integer NOT NULL,
  `uuid` char NOT NULL,
  `upload_id` text DEFAULT NULL,
  `is_successful` integer NOT NULL DEFAULT 0,
  `is_locked` integer NOT NULL DEFAULT 0,
  `name` varchar NOT NULL,
  `ignored_files` text NOT NULL,
  `disk` varchar NOT NULL,
  `checksum` varchar DEFAULT NULL,
  `bytes` integer NOT NULL DEFAULT 0,
  `completed_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `backups_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `database_hosts`;


CREATE TABLE `database_hosts` (
  `id` integer NOT NULL,
  `name` varchar NOT NULL,
  `host` varchar NOT NULL,
  `port` integer NOT NULL,
  `username` varchar NOT NULL,
  `password` text NOT NULL,
  `max_databases` integer DEFAULT NULL,
  `node_id` integer DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `database_hosts_node_id_foreign` FOREIGN KEY (`node_id`) REFERENCES `nodes` (`id`) ON DELETE SET NULL
);

DROP TABLE IF EXISTS `databases`;


CREATE TABLE `databases` (
  `id` integer NOT NULL,
  `server_id` integer NOT NULL,
  `database_host_id` integer NOT NULL,
  `database` varchar NOT NULL,
  `username` varchar NOT NULL,
  `remote` varchar NOT NULL DEFAULT '%',
  `password` text NOT NULL,
  `max_connections` integer DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `databases_database_host_id_foreign` FOREIGN KEY (`database_host_id`) REFERENCES `database_hosts` (`id`),
  CONSTRAINT `databases_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`)
);

DROP TABLE IF EXISTS `egg_mount`;


CREATE TABLE `egg_mount` (
  `egg_id` integer NOT NULL,
  `mount_id` integer NOT NULL,
  CONSTRAINT `egg_mount_egg_id_foreign` FOREIGN KEY (`egg_id`) REFERENCES `eggs` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `egg_mount_mount_id_foreign` FOREIGN KEY (`mount_id`) REFERENCES `mounts` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
);

DROP TABLE IF EXISTS `egg_variables`;


CREATE TABLE `egg_variables` (
  `id` integer NOT NULL,
  `egg_id` integer NOT NULL,
  `name` varchar NOT NULL,
  `description` text NOT NULL,
  `env_variable` varchar NOT NULL,
  `default_value` text NOT NULL,
  `user_viewable` integer NOT NULL,
  `user_editable` integer NOT NULL,
  `rules` text DEFAULT NULL,
  `sort_order` integer DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `service_variables_egg_id_foreign` FOREIGN KEY (`egg_id`) REFERENCES `eggs` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `eggs`;


CREATE TABLE `eggs` (
  `id` integer NOT NULL,
  `uuid` char NOT NULL,
  `nest_id` integer NOT NULL,
  `author` varchar NOT NULL,
  `name` varchar NOT NULL,
  `description` text DEFAULT NULL,
  `features` text DEFAULT NULL,
  `docker_images` text DEFAULT NULL,
  `file_denylist` text DEFAULT NULL,
  `update_url` text DEFAULT NULL,
  `config_files` text DEFAULT NULL,
  `config_startup` text DEFAULT NULL,
  `config_logs` text DEFAULT NULL,
  `config_stop` varchar DEFAULT NULL,
  `config_from` integer DEFAULT NULL,
  `startup` text DEFAULT NULL,
  `script_container` varchar NOT NULL DEFAULT 'alpine:3.4',
  `copy_script_from` integer DEFAULT NULL,
  `script_entry` varchar NOT NULL DEFAULT 'ash',
  `script_is_privileged` integer NOT NULL DEFAULT 1,
  `script_install` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `force_outgoing_ip` integer NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  CONSTRAINT `eggs_config_from_foreign` FOREIGN KEY (`config_from`) REFERENCES `eggs` (`id`) ON DELETE SET NULL,
  CONSTRAINT `eggs_copy_script_from_foreign` FOREIGN KEY (`copy_script_from`) REFERENCES `eggs` (`id`) ON DELETE SET NULL,
  CONSTRAINT `service_options_nest_id_foreign` FOREIGN KEY (`nest_id`) REFERENCES `nests` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `failed_jobs`;


CREATE TABLE `failed_jobs` (
  `id` integer NOT NULL,
  `uuid` varchar DEFAULT NULL,
  `connection` text NOT NULL,
  `queue` text NOT NULL,
  `payload` text NOT NULL,
  `failed_at` timestamp NOT NULL,
  `exception` text NOT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `jobs`;


CREATE TABLE `jobs` (
  `id` integer NOT NULL,
  `queue` varchar NOT NULL,
  `payload` text NOT NULL,
  `attempts` integer NOT NULL,
  `reserved_at` integer DEFAULT NULL,
  `available_at` integer NOT NULL,
  `created_at` integer NOT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `locations`;


CREATE TABLE `locations` (
  `id` integer NOT NULL,
  `short` varchar NOT NULL,
  `long` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `migrations`;


CREATE TABLE `migrations` (
  `id` integer NOT NULL,
  `migration` varchar NOT NULL,
  `batch` integer NOT NULL,
  PRIMARY KEY (`id`)
);

DROP TABLE IF EXISTS `mount_node`;


CREATE TABLE `mount_node` (
  `node_id` integer NOT NULL,
  `mount_id` integer NOT NULL,
  CONSTRAINT `mount_node_mount_id_foreign` FOREIGN KEY (`mount_id`) REFERENCES `mounts` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `mount_node_node_id_foreign` FOREIGN KEY (`node_id`) REFERENCES `nodes` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
);

DROP TABLE IF EXISTS `mount_server`;


CREATE TABLE `mount_server` (
  `server_id` integer NOT NULL,
  `mount_id` integer NOT NULL,
  CONSTRAINT `mount_server_mount_id_foreign` FOREIGN KEY (`mount_id`) REFERENCES `mounts` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `mount_server_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
);

DROP TABLE IF EXISTS `mounts`;


CREATE TABLE `mounts` (
  `id` integer NOT NULL,
  `uuid` char NOT NULL,
  `name` varchar NOT NULL,
  `description` text DEFAULT NULL,
  `source` varchar NOT NULL,
  `target` varchar NOT NULL,
  `read_only` integer NOT NULL,
  `user_mountable` integer NOT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `nests`;


CREATE TABLE `nests` (
  `id` integer NOT NULL,
  `uuid` char NOT NULL,
  `author` char NOT NULL,
  `name` varchar NOT NULL,
  `description` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `nodes`;


CREATE TABLE `nodes` (
  `id` integer NOT NULL,
  `uuid` char NOT NULL,
  `public` integer NOT NULL,
  `name` varchar NOT NULL,
  `description` text DEFAULT NULL,
  `location_id` integer NOT NULL,
  `fqdn` varchar NOT NULL,
  `scheme` varchar NOT NULL DEFAULT 'https',
  `behind_proxy` integer NOT NULL DEFAULT 0,
  `maintenance_mode` integer NOT NULL DEFAULT 0,
  `memory` integer NOT NULL,
  `memory_overallocate` integer NOT NULL DEFAULT 0,
  `disk` integer NOT NULL,
  `disk_overallocate` integer NOT NULL DEFAULT 0,
  `upload_size` integer NOT NULL DEFAULT 100,
  `daemon_token_id` char NOT NULL,
  `daemon_token` text NOT NULL,
  `daemonListen` integer NOT NULL DEFAULT 8080,
  `daemonSFTP` integer NOT NULL DEFAULT 2022,
  `daemonBase` varchar NOT NULL DEFAULT '/home/daemon-files',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `nodes_location_id_foreign` FOREIGN KEY (`location_id`) REFERENCES `locations` (`id`)
);

DROP TABLE IF EXISTS `notifications`;


CREATE TABLE `notifications` (
  `id` varchar NOT NULL,
  `type` varchar NOT NULL,
  `notifiable_type` varchar NOT NULL,
  `notifiable_id` integer NOT NULL,
  `data` text NOT NULL,
  `read_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `password_resets`;


CREATE TABLE `password_resets` (
  `email` varchar NOT NULL,
  `token` varchar NOT NULL,
  `created_at` timestamp NOT NULL);

DROP TABLE IF EXISTS `recovery_tokens`;


CREATE TABLE `recovery_tokens` (
  `id` integer NOT NULL,
  `user_id` integer NOT NULL,
  `token` varchar NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `recovery_tokens_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `schedules`;


CREATE TABLE `schedules` (
  `id` integer NOT NULL,
  `server_id` integer NOT NULL,
  `name` varchar NOT NULL,
  `cron_day_of_week` varchar NOT NULL,
  `cron_month` varchar NOT NULL,
  `cron_day_of_month` varchar NOT NULL,
  `cron_hour` varchar NOT NULL,
  `cron_minute` varchar NOT NULL,
  `is_active` integer NOT NULL,
  `is_processing` integer NOT NULL,
  `only_when_online` integer NOT NULL DEFAULT 0,
  `last_run_at` timestamp NULL DEFAULT NULL,
  `next_run_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `schedules_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `server_transfers`;


CREATE TABLE `server_transfers` (
  `id` integer NOT NULL,
  `server_id` integer NOT NULL,
  `successful` integer DEFAULT NULL,
  `old_node` integer NOT NULL,
  `new_node` integer NOT NULL,
  `old_allocation` integer NOT NULL,
  `new_allocation` integer NOT NULL,
  `old_additional_allocations` text DEFAULT NULL,
  `new_additional_allocations` text DEFAULT NULL,
  `archived` integer NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `server_transfers_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `server_variables`;


CREATE TABLE `server_variables` (
  `id` integer NOT NULL,
  `server_id` integer DEFAULT NULL,
  `variable_id` integer NOT NULL,
  `variable_value` text NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `server_variables_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE,
  CONSTRAINT `server_variables_variable_id_foreign` FOREIGN KEY (`variable_id`) REFERENCES `egg_variables` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `servers`;


CREATE TABLE `servers` (
  `id` integer NOT NULL,
  `external_id` varchar DEFAULT NULL,
  `uuid` char NOT NULL,
  `uuidShort` char NOT NULL,
  `node_id` integer NOT NULL,
  `name` varchar NOT NULL,
  `description` text NOT NULL,
  `status` varchar DEFAULT NULL,
  `skip_scripts` integer NOT NULL DEFAULT 0,
  `owner_id` integer NOT NULL,
  `memory` integer NOT NULL,
  `swap` integer NOT NULL,
  `disk` integer NOT NULL,
  `io` integer NOT NULL,
  `cpu` integer NOT NULL,
  `threads` varchar DEFAULT NULL,
  `oom_disabled` integer NOT NULL DEFAULT 0,
  `allocation_id` integer NOT NULL,
  `nest_id` integer NOT NULL,
  `egg_id` integer NOT NULL,
  `startup` text NOT NULL,
  `image` varchar NOT NULL,
  `allocation_limit` integer DEFAULT NULL,
  `database_limit` integer DEFAULT 0,
  `backup_limit` integer NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `installed_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `servers_allocation_id_foreign` FOREIGN KEY (`allocation_id`) REFERENCES `allocations` (`id`),
  CONSTRAINT `servers_egg_id_foreign` FOREIGN KEY (`egg_id`) REFERENCES `eggs` (`id`),
  CONSTRAINT `servers_nest_id_foreign` FOREIGN KEY (`nest_id`) REFERENCES `nests` (`id`),
  CONSTRAINT `servers_node_id_foreign` FOREIGN KEY (`node_id`) REFERENCES `nodes` (`id`),
  CONSTRAINT `servers_owner_id_foreign` FOREIGN KEY (`owner_id`) REFERENCES `users` (`id`)
);

DROP TABLE IF EXISTS `sessions`;


CREATE TABLE `sessions` (
  `id` varchar NOT NULL,
  `user_id` integer DEFAULT NULL,
  `ip_address` varchar DEFAULT NULL,
  `user_agent` text DEFAULT NULL,
  `payload` text NOT NULL,
  `last_activity` integer NOT NULL);

DROP TABLE IF EXISTS `settings`;


CREATE TABLE `settings` (
  `id` integer NOT NULL,
  `key` varchar NOT NULL,
  `value` text NOT NULL,
  PRIMARY KEY (`id`));

DROP TABLE IF EXISTS `subusers`;


CREATE TABLE `subusers` (
  `id` integer NOT NULL,
  `user_id` integer NOT NULL,
  `server_id` integer NOT NULL,
  `permissions` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `subusers_server_id_foreign` FOREIGN KEY (`server_id`) REFERENCES `servers` (`id`) ON DELETE CASCADE,
  CONSTRAINT `subusers_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `tasks`;


CREATE TABLE `tasks` (
  `id` integer NOT NULL,
  `schedule_id` integer NOT NULL,
  `sequence_id` integer NOT NULL,
  `action` varchar NOT NULL,
  `payload` text NOT NULL,
  `time_offset` integer NOT NULL,
  `is_queued` integer NOT NULL,
  `continue_on_failure` integer NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `tasks_schedule_id_foreign` FOREIGN KEY (`schedule_id`) REFERENCES `schedules` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `tasks_log`;


CREATE TABLE `tasks_log` (
  `id` integer NOT NULL,
  `task_id` integer NOT NULL,
  `run_time` timestamp NOT NULL,
  `run_status` integer NOT NULL,
  `response` text NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
);

DROP TABLE IF EXISTS `user_ssh_keys`;


CREATE TABLE `user_ssh_keys` (
  `id` integer NOT NULL,
  `user_id` integer NOT NULL,
  `name` varchar NOT NULL,
  `fingerprint` varchar NOT NULL,
  `public_key` text NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `user_ssh_keys_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
);

DROP TABLE IF EXISTS `users`;


CREATE TABLE `users` (
  `id` integer NOT NULL,
  `external_id` varchar DEFAULT NULL,
  `uuid` char NOT NULL,
  `username` varchar NOT NULL,
  `email` varchar NOT NULL,
  `name_first` varchar DEFAULT NULL,
  `name_last` varchar DEFAULT NULL,
  `password` text NOT NULL,
  `remember_token` varchar DEFAULT NULL,
  `language` char NOT NULL DEFAULT 'en',
  `root_admin` integer NOT NULL DEFAULT 0,
  `use_totp` integer NOT NULL,
  `totp_secret` text DEFAULT NULL,
  `totp_authenticated_at` timestamp NULL DEFAULT NULL,
  `gravatar` integer NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`));








 

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (1,'2016_01_23_195641_add_allocations_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (2,'2016_01_23_195851_add_api_keys',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (3,'2016_01_23_200044_add_api_permissions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (4,'2016_01_23_200159_add_downloads',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (5,'2016_01_23_200421_create_failed_jobs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (6,'2016_01_23_200440_create_jobs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (7,'2016_01_23_200528_add_locations',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (8,'2016_01_23_200648_add_nodes',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (9,'2016_01_23_201433_add_password_resets',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (10,'2016_01_23_201531_add_permissions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (11,'2016_01_23_201649_add_server_variables',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (12,'2016_01_23_201748_add_servers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (13,'2016_01_23_202544_add_service_options',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (14,'2016_01_23_202731_add_service_varibles',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (15,'2016_01_23_202943_add_services',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (16,'2016_01_23_203119_create_settings_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (17,'2016_01_23_203150_add_subusers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (18,'2016_01_23_203159_add_users',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (19,'2016_01_23_203947_create_sessions_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (20,'2016_01_25_234418_rename_permissions_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (21,'2016_02_07_172148_add_databases_tables',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (22,'2016_02_07_181319_add_database_servers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (23,'2016_02_13_154306_add_service_option_default_startup',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (24,'2016_02_20_155318_add_unique_service_field',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (25,'2016_02_27_163411_add_tasks_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (26,'2016_02_27_163447_add_tasks_log_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (27,'2016_03_18_155649_add_nullable_field_lastrun',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (28,'2016_08_30_212718_add_ip_alias',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (29,'2016_08_30_213301_modify_ip_storage_method',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (30,'2016_09_01_193520_add_suspension_for_servers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (31,'2016_09_01_211924_remove_active_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (32,'2016_09_02_190647_add_sftp_password_storage',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (33,'2016_09_04_171338_update_jobs_tables',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (34,'2016_09_04_172028_update_failed_jobs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (35,'2016_09_04_182835_create_notifications_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (36,'2016_09_07_163017_add_unique_identifier',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (37,'2016_09_14_145945_allow_longer_regex_field',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (38,'2016_09_17_194246_add_docker_image_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (39,'2016_09_21_165554_update_servers_column_name',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (40,'2016_09_29_213518_rename_double_insurgency',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (41,'2016_10_07_152117_build_api_log_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (42,'2016_10_14_164802_update_api_keys',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (43,'2016_10_23_181719_update_misnamed_bungee',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (44,'2016_10_23_193810_add_foreign_keys_servers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (45,'2016_10_23_201624_add_foreign_allocations',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (46,'2016_10_23_202222_add_foreign_api_keys',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (47,'2016_10_23_202703_add_foreign_api_permissions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (48,'2016_10_23_202953_add_foreign_database_servers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (49,'2016_10_23_203105_add_foreign_databases',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (50,'2016_10_23_203335_add_foreign_nodes',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (51,'2016_10_23_203522_add_foreign_permissions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (52,'2016_10_23_203857_add_foreign_server_variables',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (53,'2016_10_23_204157_add_foreign_service_options',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (54,'2016_10_23_204321_add_foreign_service_variables',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (55,'2016_10_23_204454_add_foreign_subusers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (56,'2016_10_23_204610_add_foreign_tasks',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (57,'2016_11_04_000949_add_ark_service_option_fixed',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (58,'2016_11_11_220649_add_pack_support',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (59,'2016_11_11_231731_set_service_name_unique',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (60,'2016_11_27_142519_add_pack_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (61,'2016_12_01_173018_add_configurable_upload_limit',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (62,'2016_12_02_185206_correct_service_variables',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (63,'2017_01_03_150436_fix_misnamed_option_tag',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (64,'2017_01_07_154228_create_node_configuration_tokens_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (65,'2017_01_12_135449_add_more_user_data',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (66,'2017_02_02_175548_UpdateColumnNames',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (67,'2017_02_03_140948_UpdateNodesTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (68,'2017_02_03_155554_RenameColumns',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (69,'2017_02_05_164123_AdjustColumnNames',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (70,'2017_02_05_164516_AdjustColumnNamesForServicePacks',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (71,'2017_02_09_174834_SetupPermissionsPivotTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (72,'2017_02_10_171858_UpdateAPIKeyColumnNames',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (73,'2017_03_03_224254_UpdateNodeConfigTokensColumns',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (74,'2017_03_05_212803_DeleteServiceExecutableOption',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (75,'2017_03_10_162934_AddNewServiceOptionsColumns',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (76,'2017_03_10_173607_MigrateToNewServiceSystem',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (77,'2017_03_11_215455_ChangeServiceVariablesValidationRules',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (78,'2017_03_12_150648_MoveFunctionsFromFileToDatabase',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (79,'2017_03_14_175631_RenameServicePacksToSingluarPacks',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (80,'2017_03_14_200326_AddLockedStatusToTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (81,'2017_03_16_181109_ReOrganizeDatabaseServersToDatabaseHost',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (82,'2017_03_16_181515_CleanupDatabasesDatabase',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (83,'2017_03_18_204953_AddForeignKeyToPacks',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (84,'2017_03_31_221948_AddServerDescriptionColumn',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (85,'2017_04_02_163232_DropDeletedAtColumnFromServers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (86,'2017_04_15_125021_UpgradeTaskSystem',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (87,'2017_04_20_171943_AddScriptsToServiceOptions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (88,'2017_04_21_151432_AddServiceScriptTrackingToServers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (89,'2017_04_27_145300_AddCopyScriptFromColumn',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (90,'2017_04_27_223629_AddAbilityToDefineConnectionOverSSLWithDaemonBehindProxy',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (91,'2017_05_01_141528_DeleteDownloadTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (92,'2017_05_01_141559_DeleteNodeConfigurationTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (93,'2017_06_10_152951_add_external_id_to_users',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (94,'2017_06_25_133923_ChangeForeignKeyToBeOnCascadeDelete',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (95,'2017_07_08_152806_ChangeUserPermissionsToDeleteOnUserDeletion',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (96,'2017_07_08_154416_SetAllocationToReferenceNullOnServerDelete',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (97,'2017_07_08_154650_CascadeDeletionWhenAServerOrVariableIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (98,'2017_07_24_194433_DeleteTaskWhenParentServerIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (99,'2017_08_05_115800_CascadeNullValuesForDatabaseHostWhenNodeIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (100,'2017_08_05_144104_AllowNegativeValuesForOverallocation',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (101,'2017_08_05_174811_SetAllocationUnqiueUsingMultipleFields',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (102,'2017_08_15_214555_CascadeDeletionWhenAParentServiceIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (103,'2017_08_18_215428_RemovePackWhenParentServiceOptionIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (104,'2017_09_10_225749_RenameTasksTableForStructureRefactor',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (105,'2017_09_10_225941_CreateSchedulesTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (106,'2017_09_10_230309_CreateNewTasksTableForSchedules',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (107,'2017_09_11_002938_TransferOldTasksToNewScheduler',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (108,'2017_09_13_211810_UpdateOldPermissionsToPointToNewScheduleSystem',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (109,'2017_09_23_170933_CreateDaemonKeysTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (110,'2017_09_23_173628_RemoveDaemonSecretFromServersTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (111,'2017_09_23_185022_RemoveDaemonSecretFromSubusersTable',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (112,'2017_10_02_202000_ChangeServicesToUseAMoreUniqueIdentifier',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (113,'2017_10_02_202007_ChangeToABetterUniqueServiceConfiguration',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (114,'2017_10_03_233202_CascadeDeletionWhenServiceOptionIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (115,'2017_10_06_214026_ServicesToNestsConversion',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (116,'2017_10_06_214053_ServiceOptionsToEggsConversion',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (117,'2017_10_06_215741_ServiceVariablesToEggVariablesConversion',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (118,'2017_10_24_222238_RemoveLegacySFTPInformation',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (119,'2017_11_11_161922_Add2FaLastAuthorizationTimeColumn',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (120,'2017_11_19_122708_MigratePubPrivFormatToSingleKey',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (121,'2017_12_04_184012_DropAllocationsWhenNodeIsDeleted',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (122,'2017_12_12_220426_MigrateSettingsTableToNewFormat',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (123,'2018_01_01_122821_AllowNegativeValuesForServerSwap',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (124,'2018_01_11_213943_AddApiKeyPermissionColumns',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (125,'2018_01_13_142012_SetupTableForKeyEncryption',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (126,'2018_01_13_145209_AddLastUsedAtColumn',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (127,'2018_02_04_145617_AllowTextInUserExternalId',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (128,'2018_02_10_151150_remove_unique_index_on_external_id_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (129,'2018_02_17_134254_ensure_unique_allocation_id_on_servers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (130,'2018_02_24_112356_add_external_id_column_to_servers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (131,'2018_02_25_160152_remove_default_null_value_on_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (132,'2018_02_25_160604_define_unique_index_on_users_external_id',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (133,'2018_03_01_192831_add_database_and_port_limit_columns_to_servers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (134,'2018_03_15_124536_add_description_to_nodes',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (135,'2018_05_04_123826_add_maintenance_to_nodes',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (136,'2018_09_03_143756_allow_egg_variables_to_have_longer_values',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (137,'2018_09_03_144005_allow_server_variables_to_have_longer_values',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (138,'2019_03_02_142328_set_allocation_limit_default_null',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (139,'2019_03_02_151321_fix_unique_index_to_account_for_host',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (140,'2020_03_22_163911_merge_permissions_table_into_subusers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (141,'2020_03_22_164814_drop_permissions_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (142,'2020_04_03_203624_add_threads_column_to_servers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (143,'2020_04_03_230614_create_backups_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (144,'2020_04_04_131016_add_table_server_transfers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (145,'2020_04_10_141024_store_node_tokens_as_encrypted_value',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (146,'2020_04_17_203438_allow_nullable_descriptions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (147,'2020_04_22_055500_add_max_connections_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (148,'2020_04_26_111208_add_backup_limit_to_servers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (149,'2020_05_20_234655_add_mounts_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (150,'2020_05_21_192756_add_mount_server_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (151,'2020_07_02_213612_create_user_recovery_tokens_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (152,'2020_07_09_201845_add_notes_column_for_allocations',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (153,'2020_08_20_205533_add_backup_state_column_to_backups',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (154,'2020_08_22_132500_update_bytes_to_unsigned_bigint',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (155,'2020_08_23_175331_modify_checksums_column_for_backups',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (156,'2020_09_13_110007_drop_packs_from_servers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (157,'2020_09_13_110021_drop_packs_from_api_key_permissions',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (158,'2020_09_13_110047_drop_packs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (159,'2020_09_13_113503_drop_daemon_key_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (160,'2020_10_10_165437_change_unique_database_name_to_account_for_server',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (161,'2020_10_26_194904_remove_nullable_from_schedule_name_field',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (162,'2020_11_02_201014_add_features_column_to_eggs',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (163,'2020_12_12_102435_support_multiple_docker_images_and_updates',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (164,'2020_12_14_013707_make_successful_nullable_in_server_transfers',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (165,'2020_12_17_014330_add_archived_field_to_server_transfers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (166,'2020_12_24_092449_make_allocation_fields_json',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (167,'2020_12_26_184914_add_upload_id_column_to_backups_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (168,'2021_01_10_153937_add_file_denylist_to_egg_configs',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (169,'2021_01_13_013420_add_cron_month',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (170,'2021_01_17_102401_create_audit_logs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (171,'2021_01_17_152623_add_generic_server_status_column',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (172,'2021_01_26_210502_update_file_denylist_to_json',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (173,'2021_02_23_205021_add_index_for_server_and_action',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (174,'2021_02_23_212657_make_sftp_port_unsigned_int',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (175,'2021_03_21_104718_force_cron_month_field_to_have_value_if_missing',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (176,'2021_05_01_092457_add_continue_on_failure_option_to_tasks',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (177,'2021_05_01_092523_add_only_run_when_server_online_option_to_schedules',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (178,'2021_05_03_201016_add_support_for_locking_a_backup',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (179,'2021_07_12_013420_remove_userinteraction',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (180,'2021_07_17_211512_create_user_ssh_keys_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (181,'2021_08_03_210600_change_successful_field_to_default_to_false_on_backups_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (182,'2021_08_21_175111_add_foreign_keys_to_mount_node_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (183,'2021_08_21_175118_add_foreign_keys_to_mount_server_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (184,'2021_08_21_180921_add_foreign_keys_to_egg_mount_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (185,'2022_01_25_030847_drop_google_analytics',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (186,'2022_05_07_165334_migrate_egg_images_array_to_new_format',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (187,'2022_05_28_135717_create_activity_logs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (188,'2022_05_29_140349_create_activity_log_actors_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (189,'2022_06_18_112822_track_api_key_usage_for_activity_events',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (190,'2022_08_16_214400_add_force_outgoing_ip_column_to_eggs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (191,'2022_08_16_230204_add_installed_at_column_to_servers_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (192,'2022_12_12_213937_update_mail_settings_to_new_format',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (193,'2023_01_24_210051_add_uuid_column_to_failed_jobs_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (194,'2023_02_23_191004_add_expires_at_column_to_api_keys_table',1);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (195,'2024_07_13_091852_clear_unused_allocation_notes',2);
INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES (196,'2026_05_31_000000_add_sort_order_to_egg_variables_table',2);


CREATE UNIQUE INDEX `allocations_node_id_ip_port_unique` ON `allocations` (`node_id`,`ip`,`port`);
CREATE UNIQUE INDEX `api_keys_identifier_unique` ON `api_keys` (`identifier`);
CREATE UNIQUE INDEX `backups_uuid_unique` ON `backups` (`uuid`);
CREATE UNIQUE INDEX `databases_database_host_id_username_unique` ON `databases` (`database_host_id`,`username`);
CREATE UNIQUE INDEX `databases_database_host_id_server_id_database_unique` ON `databases` (`database_host_id`,`server_id`,`database`);
CREATE UNIQUE INDEX `egg_mount_egg_id_mount_id_unique` ON `egg_mount` (`egg_id`,`mount_id`);
CREATE UNIQUE INDEX `service_options_uuid_unique` ON `eggs` (`uuid`);
CREATE UNIQUE INDEX `failed_jobs_uuid_unique` ON `failed_jobs` (`uuid`);
CREATE UNIQUE INDEX `locations_short_unique` ON `locations` (`short`);
CREATE UNIQUE INDEX `mount_node_node_id_mount_id_unique` ON `mount_node` (`node_id`,`mount_id`);
CREATE UNIQUE INDEX `mount_server_server_id_mount_id_unique` ON `mount_server` (`server_id`,`mount_id`);
CREATE UNIQUE INDEX `mounts_id_unique` ON `mounts` (`id`);
CREATE UNIQUE INDEX `mounts_uuid_unique` ON `mounts` (`uuid`);
CREATE UNIQUE INDEX `mounts_name_unique` ON `mounts` (`name`);
CREATE UNIQUE INDEX `services_uuid_unique` ON `nests` (`uuid`);
CREATE UNIQUE INDEX `nodes_uuid_unique` ON `nodes` (`uuid`);
CREATE UNIQUE INDEX `nodes_daemon_token_id_unique` ON `nodes` (`daemon_token_id`);
CREATE UNIQUE INDEX `servers_uuid_unique` ON `servers` (`uuid`);
CREATE UNIQUE INDEX `servers_uuidshort_unique` ON `servers` (`uuidShort`);
CREATE UNIQUE INDEX `servers_allocation_id_unique` ON `servers` (`allocation_id`);
CREATE UNIQUE INDEX `servers_external_id_unique` ON `servers` (`external_id`);
CREATE UNIQUE INDEX `sessions_id_unique` ON `sessions` (`id`);
CREATE UNIQUE INDEX `settings_key_unique` ON `settings` (`key`);
CREATE UNIQUE INDEX `users_uuid_unique` ON `users` (`uuid`);
CREATE UNIQUE INDEX `users_email_unique` ON `users` (`email`);
CREATE UNIQUE INDEX `users_username_unique` ON `users` (`username`);
