
/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
DROP TABLE IF EXISTS `admission_routes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `admission_routes` (
  `id` int NOT NULL AUTO_INCREMENT,
  `code` varchar(20) NOT NULL,
  `name` varchar(80) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `categories`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `categories` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(50) NOT NULL,
  `description` varchar(200) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `name` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `education_levels`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `education_levels` (
  `id` int NOT NULL AUTO_INCREMENT,
  `code` varchar(30) NOT NULL,
  `display_name` varchar(60) NOT NULL,
  `category` enum('SCHOOL','DIPLOMA','UNDERGRADUATE','POSTGRADUATE','OTHER') NOT NULL,
  `sort_order` int NOT NULL DEFAULT '0',
  `active` tinyint(1) NOT NULL DEFAULT '1',
  `stage` varchar(30) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=18 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `institution_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `institution_types` (
  `id` int NOT NULL AUTO_INCREMENT,
  `code` varchar(30) NOT NULL,
  `name` varchar(80) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `official_sources`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `official_sources` (
  `source_code` varchar(10) NOT NULL,
  `title` varchar(250) NOT NULL,
  `url` varchar(500) NOT NULL,
  `verify_note` varchar(500) DEFAULT NULL,
  `scope` varchar(200) DEFAULT NULL,
  `caution` varchar(500) DEFAULT NULL,
  PRIMARY KEY (`source_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `providers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `providers` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(200) NOT NULL,
  `provider_type` enum('GOVERNMENT','PRIVATE') NOT NULL DEFAULT 'GOVERNMENT',
  `website` varchar(500) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `name` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=105 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scholarship_admission_routes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship_admission_routes` (
  `scholarship_id` int NOT NULL,
  `admission_route_id` int NOT NULL,
  PRIMARY KEY (`scholarship_id`,`admission_route_id`),
  KEY `fk_sar_route` (`admission_route_id`),
  CONSTRAINT `fk_sar_route` FOREIGN KEY (`admission_route_id`) REFERENCES `admission_routes` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_sar_scholarship` FOREIGN KEY (`scholarship_id`) REFERENCES `scholarships` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scholarship_categories`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship_categories` (
  `scholarship_id` int NOT NULL,
  `category_id` int NOT NULL,
  PRIMARY KEY (`scholarship_id`,`category_id`),
  KEY `fk_sc_category` (`category_id`),
  CONSTRAINT `fk_sc_category` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_sc_scholarship` FOREIGN KEY (`scholarship_id`) REFERENCES `scholarships` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scholarship_levels`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship_levels` (
  `scholarship_id` int NOT NULL,
  `education_level_id` int NOT NULL,
  PRIMARY KEY (`scholarship_id`,`education_level_id`),
  KEY `education_level_id` (`education_level_id`),
  CONSTRAINT `scholarship_levels_ibfk_1` FOREIGN KEY (`scholarship_id`) REFERENCES `scholarships` (`id`) ON DELETE CASCADE,
  CONSTRAINT `scholarship_levels_ibfk_2` FOREIGN KEY (`education_level_id`) REFERENCES `education_levels` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scholarship_rules`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarship_rules` (
  `id` int NOT NULL AUTO_INCREMENT,
  `scholarship_id` int NOT NULL,
  `rule_type` enum('CATEGORY','INCOME','STATE','MARKS','QUESTION','GENDER','ADMISSION_ROUTE','INSTITUTE_TYPE','FRESH_ENTRY','COURSE') NOT NULL,
  `operator` enum('IN','LTE','GTE','EQUALS') NOT NULL,
  `value_text` varchar(200) DEFAULT NULL,
  `value_num` int DEFAULT NULL,
  `question_text` varchar(300) DEFAULT NULL,
  `mandatory` tinyint(1) NOT NULL DEFAULT '1',
  `help_text` varchar(300) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `scholarship_id` (`scholarship_id`),
  CONSTRAINT `scholarship_rules_ibfk_1` FOREIGN KEY (`scholarship_id`) REFERENCES `scholarships` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=240 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `scholarships`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarships` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(200) NOT NULL,
  `provider_name` varchar(150) NOT NULL,
  `provider_type` enum('CENTRAL','STATE','PRIVATE','NGO') NOT NULL,
  `logo_url` varchar(500) DEFAULT NULL,
  `description` varchar(1000) NOT NULL,
  `eligibility_text` text,
  `course_eligibility` text,
  `benefit_text` varchar(500) DEFAULT NULL,
  `amount_min` int DEFAULT NULL,
  `amount_max` int DEFAULT NULL,
  `income_limit_text` varchar(200) DEFAULT NULL,
  `marks_limit_text` varchar(100) DEFAULT NULL,
  `application_url` varchar(500) DEFAULT NULL,
  `info_url` varchar(500) DEFAULT NULL,
  `application_status` enum('OPEN','CLOSED','UPCOMING','UNKNOWN') NOT NULL DEFAULT 'UNKNOWN',
  `application_open_date` date DEFAULT NULL,
  `application_deadline` date DEFAULT NULL,
  `academic_year` varchar(250) DEFAULT NULL,
  `last_verified_date` date DEFAULT NULL,
  `required_documents` varchar(1000) DEFAULT NULL,
  `requires_verification_note` varchar(500) DEFAULT NULL,
  `status` enum('ACTIVE','CLOSED','UNDER_REVIEW') NOT NULL DEFAULT 'UNDER_REVIEW',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `provider_id` int DEFAULT NULL,
  `government_category` enum('GOVERNMENT','PRIVATE') DEFAULT NULL,
  `scholarship_type` varchar(150) DEFAULT NULL,
  `admission_type_text` varchar(100) DEFAULT NULL,
  `eligible_category_text` varchar(500) DEFAULT NULL,
  `gender_criteria` varchar(100) DEFAULT NULL,
  `income_limit_value` int DEFAULT NULL,
  `marks_min` int DEFAULT NULL,
  `amount_text` varchar(500) DEFAULT NULL,
  `eligible_class_text` varchar(250) DEFAULT NULL,
  `fresh_entry_class` varchar(150) DEFAULT NULL,
  `eligible_stage` varchar(40) DEFAULT NULL,
  `verification_status` enum('VERIFIED','TO_BE_REVERIFIED','NOT_CONFIRMED','ARCHIVED') NOT NULL DEFAULT 'NOT_CONFIRMED',
  `verification_note` varchar(1000) DEFAULT NULL,
  `source_code` varchar(10) DEFAULT NULL,
  `source_notes` varchar(1000) DEFAULT NULL,
  `renewal_available` varchar(200) DEFAULT NULL,
  `notification_url` varchar(500) DEFAULT NULL,
  `record_origin` enum('CURATED','LEGACY_IMPORT','SCHOOL_IMPORT') NOT NULL DEFAULT 'LEGACY_IMPORT',
  PRIMARY KEY (`id`),
  KEY `idx_scholarships_provider` (`provider_id`),
  KEY `idx_scholarships_verification` (`verification_status`),
  KEY `idx_scholarships_application` (`application_status`),
  KEY `idx_scholarships_name` (`name`),
  KEY `fk_scholarships_source` (`source_code`),
  CONSTRAINT `fk_scholarships_provider` FOREIGN KEY (`provider_id`) REFERENCES `providers` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_scholarships_source` FOREIGN KEY (`source_code`) REFERENCES `official_sources` (`source_code`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=85 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `states`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `states` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(60) NOT NULL,
  `type` enum('STATE','UT','ALL_INDIA') NOT NULL DEFAULT 'STATE',
  PRIMARY KEY (`id`),
  UNIQUE KEY `name` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=38 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `student_searches`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `student_searches` (
  `search_id` int NOT NULL AUTO_INCREMENT,
  `user_id` int DEFAULT NULL,
  `education_level_id` int DEFAULT NULL,
  `class_or_year` varchar(50) DEFAULT NULL,
  `state_name` varchar(60) DEFAULT NULL,
  `category` varchar(50) DEFAULT NULL,
  `gender` varchar(20) DEFAULT NULL,
  `income_min` int DEFAULT NULL,
  `income_max` int DEFAULT NULL,
  `marks_percentage` int DEFAULT NULL,
  `admission_route` varchar(20) DEFAULT NULL,
  `institute_type` varchar(40) DEFAULT NULL,
  `course_name` varchar(150) DEFAULT NULL,
  `branch_name` varchar(150) DEFAULT NULL,
  `year_of_study` varchar(30) DEFAULT NULL,
  `fresh_or_renewal` varchar(20) DEFAULT NULL,
  `result_count` int NOT NULL DEFAULT '0',
  `searched_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`search_id`),
  KEY `fk_ss_user` (`user_id`),
  KEY `fk_ss_level` (`education_level_id`),
  CONSTRAINT `fk_ss_level` FOREIGN KEY (`education_level_id`) REFERENCES `education_levels` (`id`) ON DELETE SET NULL,
  CONSTRAINT `fk_ss_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `full_name` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `provider` enum('LOCAL','GOOGLE') NOT NULL DEFAULT 'LOCAL',
  `google_id` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `v_active_applications`;
/*!50001 DROP VIEW IF EXISTS `v_active_applications`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_active_applications` AS SELECT 
 1 AS `id`,
 1 AS `name`,
 1 AS `provider_name`,
 1 AS `application_open_date`,
 1 AS `application_deadline`,
 1 AS `verification_status`,
 1 AS `last_verified_date`*/;
SET character_set_client = @saved_cs_client;
DROP TABLE IF EXISTS `v_scholarship_overview`;
/*!50001 DROP VIEW IF EXISTS `v_scholarship_overview`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_scholarship_overview` AS SELECT 
 1 AS `id`,
 1 AS `name`,
 1 AS `provider_name`,
 1 AS `provider_master_name`,
 1 AS `government_category`,
 1 AS `scholarship_type`,
 1 AS `application_status`,
 1 AS `application_deadline`,
 1 AS `verification_status`,
 1 AS `last_verified_date`,
 1 AS `income_limit_value`,
 1 AS `amount_max`,
 1 AS `record_origin`,
 1 AS `levels`,
 1 AS `categories`*/;
SET character_set_client = @saved_cs_client;
/*!50001 DROP VIEW IF EXISTS `v_active_applications`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_active_applications` AS select `scholarships`.`id` AS `id`,`scholarships`.`name` AS `name`,`scholarships`.`provider_name` AS `provider_name`,`scholarships`.`application_open_date` AS `application_open_date`,`scholarships`.`application_deadline` AS `application_deadline`,`scholarships`.`verification_status` AS `verification_status`,`scholarships`.`last_verified_date` AS `last_verified_date` from `scholarships` where ((`scholarships`.`application_status` = 'OPEN') and ((`scholarships`.`application_deadline` is null) or (`scholarships`.`application_deadline` >= curdate()))) order by (`scholarships`.`application_deadline` is null),`scholarships`.`application_deadline` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!50001 DROP VIEW IF EXISTS `v_scholarship_overview`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_scholarship_overview` AS select `s`.`id` AS `id`,`s`.`name` AS `name`,`s`.`provider_name` AS `provider_name`,`p`.`name` AS `provider_master_name`,`s`.`government_category` AS `government_category`,`s`.`scholarship_type` AS `scholarship_type`,`s`.`application_status` AS `application_status`,`s`.`application_deadline` AS `application_deadline`,`s`.`verification_status` AS `verification_status`,`s`.`last_verified_date` AS `last_verified_date`,`s`.`income_limit_value` AS `income_limit_value`,`s`.`amount_max` AS `amount_max`,`s`.`record_origin` AS `record_origin`,group_concat(distinct `el`.`display_name` order by `el`.`sort_order` ASC separator ', ') AS `levels`,group_concat(distinct `c`.`name` order by `c`.`name` ASC separator ', ') AS `categories` from (((((`scholarships` `s` left join `providers` `p` on((`p`.`id` = `s`.`provider_id`))) left join `scholarship_levels` `sl` on((`sl`.`scholarship_id` = `s`.`id`))) left join `education_levels` `el` on((`el`.`id` = `sl`.`education_level_id`))) left join `scholarship_categories` `sc` on((`sc`.`scholarship_id` = `s`.`id`))) left join `categories` `c` on((`c`.`id` = `sc`.`category_id`))) group by `s`.`id`,`s`.`name`,`s`.`provider_name`,`p`.`name`,`s`.`government_category`,`s`.`scholarship_type`,`s`.`application_status`,`s`.`application_deadline`,`s`.`verification_status`,`s`.`last_verified_date`,`s`.`income_limit_value`,`s`.`amount_max`,`s`.`record_origin` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

