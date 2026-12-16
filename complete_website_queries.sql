-- =============================================================
-- COMPLETE MYSQL DATABASE STRUCTURE (SANITIZED HEADER)
-- Source: repository schema.sql + migrations 006/007 (additive)
-- NOTE: Sensitive/user-specific INSERT data is intentionally excluded.
-- NOTE: Destructive DROP statements removed for safety.
-- =============================================================

CREATE DATABASE IF NOT EXISTS scholarship_db CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE scholarship_db;

-- MySQL dump 10.13  Distrib 8.0.46, for Win64 (x86_64)
--
-- Host: localhost    Database: scholarship_db
-- ------------------------------------------------------
-- Server version	8.0.46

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

--
-- Table structure for table `admission_routes`
--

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

--
-- Dumping data for table `admission_routes`
--

LOCK TABLES `admission_routes` WRITE;
/*!40000 ALTER TABLE `admission_routes` DISABLE KEYS */;
INSERT INTO `admission_routes` VALUES (1,'KCET','KCET - first-year degree entrance'),(2,'DCET','DCET - lateral-entry diploma route'),(3,'OTHER','Other admission route'),(4,'NA','Not applicable');
/*!40000 ALTER TABLE `admission_routes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `categories`
--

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

--
-- Dumping data for table `categories`
--

LOCK TABLES `categories` WRITE;
/*!40000 ALTER TABLE `categories` DISABLE KEYS */;
INSERT INTO `categories` VALUES (1,'General','General / open category'),(2,'OBC','Other Backward Classes'),(3,'SC','Scheduled Castes'),(4,'ST','Scheduled Tribes'),(5,'EWS','Economically Weaker Sections'),(6,'Minority','Notified minority communities'),(7,'EBC','Economically Backward Classes'),(8,'DNT','De-notified, Nomadic and Semi-Nomadic Tribes'),(9,'Other','Any other notified category');
/*!40000 ALTER TABLE `categories` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `education_levels`
--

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

--
-- Dumping data for table `education_levels`
--

LOCK TABLES `education_levels` WRITE;
/*!40000 ALTER TABLE `education_levels` DISABLE KEYS */;
INSERT INTO `education_levels` VALUES (1,'CLASS_1','Class 1','SCHOOL',1,1,'PRIMARY'),(2,'CLASS_2','Class 2','SCHOOL',2,1,'PRIMARY'),(3,'CLASS_3','Class 3','SCHOOL',3,1,'PRIMARY'),(4,'CLASS_4','Class 4','SCHOOL',4,1,'PRIMARY'),(5,'CLASS_5','Class 5','SCHOOL',5,1,'PRIMARY'),(6,'CLASS_6','Class 6','SCHOOL',6,1,'UPPER_PRIMARY'),(7,'CLASS_7','Class 7','SCHOOL',7,1,'UPPER_PRIMARY'),(8,'CLASS_8','Class 8','SCHOOL',8,1,'UPPER_PRIMARY'),(9,'CLASS_9','Class 9','SCHOOL',9,1,'SECONDARY'),(10,'CLASS_10','Class 10','SCHOOL',10,1,'SECONDARY'),(11,'CLASS_11','Class 11','SCHOOL',11,1,'HIGHER_SECONDARY'),(12,'CLASS_12','Class 12','SCHOOL',12,1,'HIGHER_SECONDARY'),(13,'DIPLOMA','Diploma','DIPLOMA',13,1,'DIPLOMA'),(14,'UG','Undergraduate degree (BA, BSc, BCom, BTech, BE)','UNDERGRADUATE',15,1,'UNDERGRADUATE'),(15,'PG','Postgraduate degree','POSTGRADUATE',16,1,'POSTGRADUATE'),(16,'OTHER','Other eligible courses','OTHER',17,1,'OTHER'),(17,'ITI','ITI (Industrial Training Institute)','OTHER',14,1,'ITI');
/*!40000 ALTER TABLE `education_levels` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `institution_types`
--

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

--
-- Dumping data for table `institution_types`
--

LOCK TABLES `institution_types` WRITE;
/*!40000 ALTER TABLE `institution_types` DISABLE KEYS */;
INSERT INTO `institution_types` VALUES (1,'GOVERNMENT','Government'),(2,'AIDED','Government-aided'),(3,'PRIVATE','Private'),(4,'NOT_SURE','Not sure');
/*!40000 ALTER TABLE `institution_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `official_sources`
--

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

--
-- Dumping data for table `official_sources`
--

LOCK TABLES `official_sources` WRITE;
/*!40000 ALTER TABLE `official_sources` DISABLE KEYS */;
INSERT INTO `official_sources` VALUES ('S01','National Scholarship Portal - All Scholarships','https://scholarships.gov.in/All-Scholarships','Current academic-year schemes, names, application open/close dates and FAQs','AY 2026-27 portal view accessed 11-Dec-2026','Portal status can change; check the live page before displaying an application as open.'),('S02','National Scholarship Portal - Pre/Post Matric listings','https://scholarships.gov.in/fresh1819/All-Scholarships','Pre-matric and post-matric scheme listings and dates','AY 2026-27 portal view accessed 11-Dec-2026','Check scheme specification and state applicability, not just the listing title.'),('S03','Ministry of Education - NMMSS scheme guideline','https://www.education.gov.in/sites/upload_files/mhrd/files/upload_document/Scheme_NMMS.pdf','Original scheme structure, fresh award at Class IX and continuation conditions','Older guideline document','Contains older amounts/income limits; do not use older figures as current without confirmation.'),('S04','Ministry of Education - Annual Report 2024-25','https://www.education.gov.in/sites/upload_files/mhrd/files/document-reports/MoE_AR_En.pdf','More recent reported NMMSS amount and income ceiling','Annual Report 2024-25','Verify the 2026-27 notification because annual-report figures may not replace current instructions.'),('S05','Ministry of Social Justice - PM YASASVI scheme guidelines','https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf','Pre-matric OBC/EBC/DNT and Top Class School education conditions','Scheme guideline document','Confirm current-year amendment, school list, class slots and Karnataka status.'),('S06','Ministry of Social Justice - PM YASASVI overview','https://socialjustice.gov.in/schemes/101','Scheme components and current Ministry updates','Ministry scheme page','Follow the latest linked notice/guidelines.'),('S07','NSP - Labour Ministry scholarship guidelines (Beedi/Cine/IOMC/LSDM)','https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf','Worker conditions, income ceiling, class-wise amount and documents','Guideline available on NSP, accessed 11-Dec-2026','Applies only to eligible worker families; not a general scholarship.');
/*!40000 ALTER TABLE `official_sources` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `password_reset_tokens`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `password_reset_tokens` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `token_hash` char(64) NOT NULL,
  `expires_at` datetime NOT NULL,
  `used_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `request_ip` varchar(45) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_password_reset_token_hash` (`token_hash`),
  KEY `idx_password_reset_user` (`user_id`),
  KEY `idx_password_reset_expiry` (`expires_at`),
  CONSTRAINT `fk_password_reset_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `password_reset_tokens`
--

LOCK TABLES `password_reset_tokens` WRITE;
/*!40000 ALTER TABLE `password_reset_tokens` DISABLE KEYS */;
/*!40000 ALTER TABLE `password_reset_tokens` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `providers`
--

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

--
-- Dumping data for table `providers`
--

LOCK TABLES `providers` WRITE;
/*!40000 ALTER TABLE `providers` DISABLE KEYS */;
INSERT INTO `providers` VALUES (1,'AICTE','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(2,'AICTE / Ministry of Education','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(3,'Department of Empowerment of Persons with Disabilities / NSP','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(4,'Department of Higher Education, Ministry of Education','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(5,'Department of School Education & Literacy, Ministry of Education','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(6,'Department of Social Justice & Empowerment, Government of India','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(7,'Department of Social Justice & Empowerment; implemented by State/UT','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(8,'DevOn / BMSCE-listed programme','PRIVATE',NULL,'2026-12-11 17:45:23'),(9,'Foundation for Excellence','PRIVATE',NULL,'2026-12-11 17:45:23'),(10,'HDFC Bank CSR / Buddy4Study','PRIVATE',NULL,'2026-12-11 17:45:23'),(11,'Huawei / BMSCE-listed programme','PRIVATE',NULL,'2026-12-11 17:45:23'),(12,'IDFC FIRST Bank','PRIVATE',NULL,'2026-12-11 17:45:23'),(13,'IEEE India Philanthropy / Quest Global','PRIVATE',NULL,'2026-12-11 17:45:23'),(14,'J. T. Viswanathan Educational Trust / BMSCE','PRIVATE',NULL,'2026-12-11 17:45:23'),(15,'Karnataka Government / relevant welfare or defence department','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(16,'Karnataka Social Welfare Department / SSP','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(17,'Karnataka State Scholarship Portal / concerned department','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(18,'Kendriya Sainik Board / Ministry of Defence','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(19,'Ministry of Labour & Employment, Government of India','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(20,'Ministry of Minority Affairs / State department','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(21,'Ministry of Social Justice and Empowerment / State department','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(22,'Ministry of Tribal Affairs','GOVERNMENT',NULL,'2026-12-11 17:45:23'),(23,'Reliance Foundation','PRIVATE',NULL,'2026-12-11 17:45:23'),(24,'Sitaram Jindal Foundation','PRIVATE',NULL,'2026-12-11 17:45:23'),(25,'Swami Dayanand Education Foundation','PRIVATE',NULL,'2026-12-11 17:45:23'),(26,'Trust / BMSCE-listed scholarship','PRIVATE',NULL,'2026-12-11 17:45:23');
/*!40000 ALTER TABLE `providers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship_admission_routes`
--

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

--
-- Dumping data for table `scholarship_admission_routes`
--

LOCK TABLES `scholarship_admission_routes` WRITE;
/*!40000 ALTER TABLE `scholarship_admission_routes` DISABLE KEYS */;
INSERT INTO `scholarship_admission_routes` VALUES (1,1),(2,1),(3,1),(58,1),(59,1),(61,1),(62,1),(63,1),(64,1),(65,1),(66,1),(67,1),(68,1),(69,1),(70,1),(71,1),(72,1),(73,1),(74,1),(75,1),(76,1),(77,1),(78,1),(79,1),(58,2),(59,2),(61,2),(62,2),(63,2),(64,2),(65,2),(66,2),(67,2),(68,2),(70,2),(72,2),(73,2),(74,2),(75,2),(76,2),(77,2),(78,2),(1,3),(2,3),(3,3),(58,3),(59,3),(61,3),(62,3),(63,3),(64,3),(65,3),(66,3),(67,3),(68,3),(69,3),(70,3),(71,3),(72,3),(73,3),(74,3),(75,3),(76,3),(77,3),(78,3),(79,3);
/*!40000 ALTER TABLE `scholarship_admission_routes` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship_categories`
--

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

--
-- Dumping data for table `scholarship_categories`
--

LOCK TABLES `scholarship_categories` WRITE;
/*!40000 ALTER TABLE `scholarship_categories` DISABLE KEYS */;
INSERT INTO `scholarship_categories` VALUES (1,1),(2,1),(3,1),(58,1),(59,1),(60,1),(64,1),(67,1),(69,1),(70,1),(71,1),(72,1),(73,1),(74,1),(75,1),(76,1),(77,1),(78,1),(79,1),(80,1),(81,1),(82,1),(1,2),(2,2),(3,2),(58,2),(59,2),(60,2),(61,2),(62,2),(64,2),(67,2),(69,2),(70,2),(71,2),(72,2),(73,2),(74,2),(75,2),(76,2),(77,2),(78,2),(79,2),(80,2),(81,2),(82,2),(83,2),(84,2),(1,3),(2,3),(3,3),(58,3),(59,3),(60,3),(61,3),(63,3),(64,3),(67,3),(69,3),(70,3),(71,3),(72,3),(73,3),(74,3),(75,3),(76,3),(77,3),(78,3),(79,3),(80,3),(81,3),(82,3),(1,4),(2,4),(3,4),(58,4),(59,4),(60,4),(61,4),(63,4),(64,4),(65,4),(67,4),(68,4),(69,4),(70,4),(71,4),(72,4),(73,4),(74,4),(75,4),(76,4),(77,4),(78,4),(79,4),(80,4),(81,4),(82,4),(1,5),(2,5),(3,5),(58,5),(59,5),(60,5),(64,5),(67,5),(69,5),(70,5),(71,5),(72,5),(73,5),(74,5),(75,5),(76,5),(77,5),(78,5),(79,5),(80,5),(81,5),(82,5),(1,6),(2,6),(3,6),(58,6),(59,6),(60,6),(61,6),(64,6),(66,6),(67,6),(69,6),(70,6),(71,6),(72,6),(73,6),(74,6),(75,6),(76,6),(77,6),(78,6),(79,6),(80,6),(81,6),(82,6),(1,7),(2,7),(3,7),(58,7),(59,7),(60,7),(61,7),(62,7),(64,7),(67,7),(69,7),(70,7),(71,7),(72,7),(73,7),(74,7),(75,7),(76,7),(77,7),(78,7),(79,7),(80,7),(81,7),(82,7),(83,7),(84,7),(1,8),(2,8),(3,8),(58,8),(59,8),(60,8),(62,8),(64,8),(67,8),(69,8),(70,8),(71,8),(72,8),(73,8),(74,8),(75,8),(76,8),(77,8),(78,8),(79,8),(80,8),(81,8),(82,8),(83,8),(84,8);
/*!40000 ALTER TABLE `scholarship_categories` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship_levels`
--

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

--
-- Dumping data for table `scholarship_levels`
--

LOCK TABLES `scholarship_levels` WRITE;
/*!40000 ALTER TABLE `scholarship_levels` DISABLE KEYS */;
INSERT INTO `scholarship_levels` VALUES (80,1),(80,2),(80,3),(80,4),(80,5),(80,6),(80,7),(80,8),(80,9),(82,9),(83,9),(84,9),(80,10),(82,10),(83,10),(84,10),(61,11),(62,11),(63,11),(64,11),(66,11),(81,11),(82,11),(83,11),(61,12),(62,12),(63,12),(64,12),(66,12),(81,12),(82,12),(83,12),(58,13),(59,13),(60,13),(61,13),(62,13),(63,13),(64,13),(66,13),(69,13),(73,13),(76,13),(81,13),(1,14),(2,14),(3,14),(58,14),(59,14),(60,14),(61,14),(62,14),(63,14),(64,14),(65,14),(66,14),(67,14),(68,14),(69,14),(70,14),(71,14),(72,14),(73,14),(74,14),(75,14),(76,14),(77,14),(78,14),(79,14),(81,14),(2,15),(61,15),(62,15),(63,15),(64,15),(65,15),(66,15),(61,17),(62,17),(63,17),(64,17),(66,17),(81,17);
/*!40000 ALTER TABLE `scholarship_levels` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarship_rules`
--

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

--
-- Dumping data for table `scholarship_rules`
--

LOCK TABLES `scholarship_rules` WRITE;
/*!40000 ALTER TABLE `scholarship_rules` DISABLE KEYS */;
INSERT INTO `scholarship_rules` VALUES (4,2,'INCOME','LTE',NULL,450000,NULL,1,NULL),(5,2,'MARKS','GTE',NULL,80,NULL,0,NULL),(6,2,'STATE','','All India',NULL,NULL,1,NULL),(7,2,'CATEGORY','','General,OBC,SC,ST,Minority',NULL,NULL,0,NULL),(8,1,'INCOME','LTE',NULL,1500000,NULL,1,NULL),(9,1,'MARKS','GTE',NULL,60,NULL,0,NULL),(10,1,'STATE','','All India',NULL,NULL,1,NULL),(11,1,'CATEGORY','','General,OBC,SC,ST,Minority',NULL,NULL,0,NULL),(12,3,'INCOME','LTE',NULL,400000,NULL,1,NULL),(13,3,'STATE','','All India',NULL,NULL,1,NULL),(14,3,'CATEGORY','','General,OBC,SC,ST,Minority',NULL,NULL,0,NULL),(163,1,'ADMISSION_ROUTE','IN','KCET,OTHER',NULL,NULL,1,'First-year route only; DCET/lateral entry is not covered by this scheme.'),(164,2,'ADMISSION_ROUTE','IN','KCET,OTHER',NULL,NULL,1,'First-year route only; DCET/lateral entry is not covered by this scheme.'),(165,3,'ADMISSION_ROUTE','IN','KCET,OTHER',NULL,NULL,1,'First-year route only; DCET/lateral entry is not covered by this scheme.'),(166,1,'FRESH_ENTRY','EQUALS','FRESH',NULL,NULL,1,'This scheme is for fresh/first-year applicants; confirm renewal rules.'),(167,3,'FRESH_ENTRY','EQUALS','FRESH',NULL,NULL,1,'This scheme is for fresh/first-year applicants; confirm renewal rules.'),(168,58,'INCOME','LTE',NULL,800000,NULL,1,'Family income must be within the limit stated on the official page.'),(169,58,'GENDER','EQUALS','Female',NULL,NULL,1,'This scheme is restricted to girl students.'),(170,58,'STATE','IN','All India',NULL,NULL,1,NULL),(171,58,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(172,59,'INCOME','LTE',NULL,800000,NULL,1,'Family income must be within the limit stated on the official page.'),(173,59,'STATE','IN','All India',NULL,NULL,1,NULL),(174,59,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(175,60,'STATE','IN','All India',NULL,NULL,1,NULL),(176,61,'CATEGORY','IN','SC,ST,OBC,EBC,Minority',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(177,61,'STATE','IN','Karnataka',NULL,NULL,1,NULL),(178,61,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(179,62,'CATEGORY','IN','OBC,EBC,DNT',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(180,62,'STATE','IN','All India',NULL,NULL,1,NULL),(181,62,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(182,63,'CATEGORY','IN','SC,ST',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(183,63,'STATE','IN','Karnataka',NULL,NULL,1,NULL),(184,63,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(185,64,'STATE','IN','All India',NULL,NULL,1,NULL),(186,64,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(187,65,'CATEGORY','IN','ST',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(188,65,'STATE','IN','All India',NULL,NULL,1,NULL),(189,65,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(190,66,'CATEGORY','IN','Minority',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(191,66,'STATE','IN','All India',NULL,NULL,1,NULL),(192,66,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(193,67,'STATE','IN','All India',NULL,NULL,1,NULL),(194,67,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(195,68,'CATEGORY','IN','ST',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(196,68,'STATE','IN','Karnataka',NULL,NULL,1,NULL),(197,68,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(198,69,'STATE','IN','All India',NULL,NULL,1,NULL),(199,69,'ADMISSION_ROUTE','IN','KCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(200,70,'INCOME','LTE',NULL,250000,NULL,1,'Family income must be within the limit stated on the official page.'),(201,70,'MARKS','GTE',NULL,55,NULL,1,'Minimum academic marks stated in the scheme criteria.'),(202,70,'STATE','IN','All India',NULL,NULL,1,NULL),(203,70,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(204,71,'INCOME','LTE',NULL,600000,NULL,1,'Family income must be within the limit stated on the official page.'),(205,71,'STATE','IN','All India',NULL,NULL,1,NULL),(206,71,'ADMISSION_ROUTE','IN','KCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(207,71,'FRESH_ENTRY','EQUALS','FRESH',NULL,NULL,1,'First-year / fresh applicants only.'),(208,72,'GENDER','EQUALS','Female',NULL,NULL,1,'This scheme is restricted to girl students.'),(209,72,'STATE','IN','All India',NULL,NULL,1,NULL),(210,72,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(211,73,'STATE','IN','All India',NULL,NULL,1,NULL),(212,73,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(213,74,'STATE','IN','All India',NULL,NULL,1,NULL),(214,74,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(215,75,'STATE','IN','All India',NULL,NULL,1,NULL),(216,75,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(217,76,'STATE','IN','All India',NULL,NULL,1,NULL),(218,76,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(219,77,'STATE','IN','All India',NULL,NULL,1,NULL),(220,77,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(221,78,'STATE','IN','All India',NULL,NULL,1,NULL),(222,78,'ADMISSION_ROUTE','IN','KCET,DCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(223,79,'STATE','IN','All India',NULL,NULL,1,NULL),(224,79,'ADMISSION_ROUTE','IN','KCET,OTHER',NULL,NULL,1,'Admission route must match the scheme wording (KCET and DCET are separate).'),(225,80,'INCOME','LTE',NULL,252000,NULL,1,'Family income must be within the limit stated on the official page.'),(226,80,'STATE','IN','All India',NULL,NULL,1,NULL),(227,80,'INSTITUTE_TYPE','IN','Government,Government-aided',NULL,NULL,1,'The scheme requires a Government or Government-aided institution.'),(228,81,'INCOME','LTE',NULL,252000,NULL,1,'Family income must be within the limit stated on the official page.'),(229,81,'STATE','IN','All India',NULL,NULL,1,NULL),(230,82,'INCOME','LTE',NULL,350000,NULL,1,'Family income must be within the limit stated on the official page.'),(231,82,'STATE','IN','All India',NULL,NULL,1,NULL),(232,82,'INSTITUTE_TYPE','IN','Government,Government-aided',NULL,NULL,1,'The scheme requires a Government or Government-aided institution.'),(233,83,'CATEGORY','IN','OBC,EBC,DNT',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(234,83,'INCOME','LTE',NULL,250000,NULL,1,'Family income must be within the limit stated on the official page.'),(235,83,'STATE','IN','All India',NULL,NULL,1,NULL),(236,84,'CATEGORY','IN','OBC,EBC,DNT',NULL,NULL,1,'Open only to the categories listed in the workbook.'),(237,84,'INCOME','LTE',NULL,250000,NULL,1,'Family income must be within the limit stated on the official page.'),(238,84,'STATE','IN','All India',NULL,NULL,1,NULL),(239,84,'INSTITUTE_TYPE','IN','Government,Government-aided',NULL,NULL,1,'The scheme requires a Government or Government-aided institution.');
/*!40000 ALTER TABLE `scholarship_rules` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarships`
--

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

--
-- Dumping data for table `scholarships`
--

LOCK TABLES `scholarships` WRITE;
/*!40000 ALTER TABLE `scholarships` DISABLE KEYS */;
INSERT INTO `scholarships` VALUES (1,'Reliance Foundation Undergraduate Scholarships','Reliance Foundation','PRIVATE','https://www.scholarships.reliancefoundation.org/favicon.png','Reliance Foundation Undergraduate Scholarships support up to 5,000 meritorious students based on a merit-cum-means criteria for their undergraduate education. Students with household income under ?15 lakh enrolled in the first year of a regular full-time undergraduate degree in any stream can apply. The programme also aims to encourage applications by girls and specially-abled students.','Be a resident Indian citizen. Passed Standard 12th with minimum 60%. Currently enrolled in the 1st year (academic year 2026-27) of a regular full-time undergraduate degree course in any stream. Household income < ?15 lakhs (preference given to applicants with household income below ?2.5 lakhs). Aptitude Test is mandatory.','Regular full-time undergraduate degree course in any stream. First year students only (not eligible if enrolled in 2nd year or higher, or started in 2025-26 or before). Not eligible for diploma after 10th, 2-year & 6-year undergraduate degree courses.','Scholarship grant of up to ?2 lakhs over the duration of the undergraduate degree programme. Opportunity to be part of Reliance Foundation Scholar and Alumni Community with mentorship and networking support.',50000,200000,'Household income < ?15 lakhs per annum (preference to < ?2.5 lakhs)','Minimum 60% marks in Class 12','https://scholarshipportal.reliancefoundation.org/RegisterScholar','https://www.scholarships.reliancefoundation.org/UG_Scholarship','CLOSED','2026-08-14','2026-10-05','2026-27','2026-11-03','Income Proof (issued by relevant authority), Official Disability Certificate (if applicable), Academic documents as requested during application','Applications for 2026-27 are closed. Check the official page for the next cycle.','ACTIVE','2026-10-29 18:27:32','2026-12-11 17:51:23',23,'PRIVATE','Merit-cum-means','KCET first-year','Indian citizens; merit-cum-means','All (encourages girls and specially-abled students)',1500000,60,'Up to Γé╣2 lakh over degree duration','UG first year (regular full-time course)','First year UG','UNDERGRADUATE','VERIFIED','Verified against the official Reliance Foundation UG scholarship page (2026-27 cycle).',NULL,'Workbook duplicate not re-inserted. Curated record retained.','Multi-year award subject to conditions','https://scholarships.reliancefoundation.org/UG_Scholarship.aspx','CURATED'),(2,'NSP Central Sector Scheme of Scholarship for College and University Students','Department of Higher Education, Ministry of Education, Government of India','CENTRAL','https://scholarships.gov.in/public/assets/images/Emblem_of_India.svg','Scholarship for meritorious students from low-income families to pursue higher education.','Students who have passed Class 12 with minimum 80th percentile and family income below ?4,50,000 per annum.','Regular courses at Graduate/Post Graduate level in recognized Colleges/Universities.','Annual scholarship',10000,20000,'Family income below ?4,50,000 per annum','Minimum 80th percentile in Class 12','https://scholarships.gov.in/','https://scholarships.gov.in/public/schemeGuidelines/CSSS_Guidelines.pdf','UNKNOWN',NULL,NULL,'2025-26','2026-11-02','Class 10 and 12 mark sheets, Income certificate, Admission proof, Bank account details','Current 2026-27 application dates are not confirmed. Check the NSP portal before applying.','ACTIVE','2026-11-02 06:35:35','2026-12-11 17:51:23',4,'GOVERNMENT','Merit-cum-means','KCET first-year','Students meeting Class 12 board merit and income conditions','All',450000,80,'Generally Γé╣12,000/year for the first three UG years; verify current rules.','UG (regular course)','First year UG','UNDERGRADUATE','VERIFIED','Verified against the National Scholarship Portal scheme page.','S01','Workbook duplicate not re-inserted. Curated record retained.','Yes, as per scheme rules','https://scholarships.gov.in/All-Scholarships','CURATED'),(3,'Foundation For Excellence (FFE) Scholarships','Foundation For Excellence','PRIVATE','https://ffe.org/wp-content/uploads/2020/10/Copy-of-Nutrasphere-3000x1000-2-1024x171.png','Foundation For Excellence (FFE) awards scholarships to academically bright students from financially constrained backgrounds pursuing professional courses like Engineering, Medicine and Law. Scholarships are awarded based on merit (entrance exam rank) and means.','Only First-Year students pursuing B.E./B.Tech, Integrated 5-Year Dual-Degree M.Tech, MBBS or LLB are eligible. Must have passed XII after 2024. Admission based on state/national level entrance exam rank. Family income less than ?4.00 lakhs per annum.','Professional Degree Courses: B.E./B.Tech, Integrated 5-Year Dual-Degree M.Tech, MBBS, LLB (5-year integrated). Admission through JEE Main/Advanced, NEET, CLAT/MHCET Law/other state law entrance exams as applicable. Diploma lateral entry, B.Arch, BDS not eligible.','Financial support for tuition/expenses. Beyond scholarships includes employability skills training, mentorship program and career guidance.',10000,100000,'Annual family income less than ?4.00 lakhs','Based on entrance exam rank as per course/state (varies by course and state)','https://ffe.org/scholarships/','https://ffe.org/scholarships/','UNKNOWN',NULL,NULL,'2026-27','2026-11-03','XII Marksheet, Entrance Rank Certificate, Counselling Letter for Seat Allotment, Family Income Certificate/Salary Slip/IT Return, E-Aadhaar, Tuition/Hostel/Mess Paid Receipts, Bank Passbook Copy, Bonafide certificate from college, Fee Structure issued by College, Parents/Guardians Declaration','Current cycle dates are not confirmed. Check the FFE portal before applying.','ACTIVE','2026-11-03 17:53:11','2026-12-11 17:51:23',9,'PRIVATE','Merit-cum-means professional education support','KCET first-year','Financially disadvantaged, academically meritorious students','All',400000,NULL,'Financial assistance as per selection and current programme rules.','First-year B.E./B.Tech/MBBS/LLB students','First year','UNDERGRADUATE','VERIFIED','Verified against the official FFE scholarships page.',NULL,'Workbook duplicate not re-inserted. Curated record retained.','As per FFE rules','https://ffe.org/scholarships/','CURATED'),(58,'AICTE Pragati Scholarship ΓÇô Technical Degree','AICTE / Ministry of Education','CENTRAL',NULL,'Admission to 1st-year degree or 2nd-year degree through lateral entry in AICTE-approved institution; income limit applies.','Admission to 1st-year degree or 2nd-year degree through lateral entry in AICTE-approved institution; income limit applies.','See scheme-specific criteria','Γé╣50,000/year under published AICTE degree guidelines; verify current cycle rules.',50000,50000,'Up to Γé╣8 lakh/year',NULL,'https://scholarships.gov.in/All-Scholarships','https://scholarships.gov.in/public/schemeGuidelines/AICTE/AICTE_2010_G.pdf','CLOSED','2026-06-01','2026-11-30','Existing workbook draft; academic year varies',NULL,'Aadhaar/OTR, income certificate, admission proof, qualifying marksheet, bank details, photograph/signature and institute verification; confirm current checklist.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',2,'GOVERNMENT','Merit-based, technical degree','BOTH ΓÇô','Girl students; maximum two girl children per family','Female only',800000,NULL,'Γé╣50,000/year under published AICTE degree guidelines; verify current cycle rules.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Yes','https://scholarships.gov.in/public/schemeGuidelines/AICTE/AICTE_2010_G.pdf','LEGACY_IMPORT'),(59,'AICTE Saksham Scholarship ΓÇô Technical Degree','AICTE / Ministry of Education','CENTRAL',NULL,'Student must meet disability and admission conditions in current AICTE guidelines.','Student must meet disability and admission conditions in current AICTE guidelines.','See scheme-specific criteria','As per current AICTE scheme notification; verify before publishing.',NULL,NULL,'Up to Γé╣8 lakh/year (verify current rules)',NULL,'https://scholarships.gov.in/All-Scholarships','https://scholarships.gov.in/All-Scholarships','CLOSED','2026-06-01','2026-11-30','Existing workbook draft; academic year varies',NULL,'Disability certificate, income certificate, Aadhaar/OTR, admission proof, qualifying marksheet, bank details, photograph/signature.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',2,'GOVERNMENT','Welfare-based, technical degree','BOTH ΓÇô','Students with benchmark disability (generally 40% or above)','All',800000,NULL,'As per current AICTE scheme notification; verify before publishing.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Yes, subject to scheme rules','https://scholarships.gov.in/All-Scholarships','LEGACY_IMPORT'),(60,'AICTE Swanath Scholarship ΓÇô Technical Degree','AICTE / Ministry of Education','CENTRAL',NULL,'Must fall within one of the notified welfare categories and meet admission/course conditions.','Must fall within one of the notified welfare categories and meet admission/course conditions.','See scheme-specific criteria','As per current AICTE notification; verify current amount.',NULL,NULL,'Check current scheme guidelines',NULL,'https://scholarships.gov.in/All-Scholarships','https://scholarships.gov.in/All-Scholarships','CLOSED','2026-06-01','2026-11-30','Existing workbook draft; academic year varies',NULL,'Relevant death/service certificate, income proof if required, Aadhaar/OTR, admission proof, marksheet, bank details and photograph.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',2,'GOVERNMENT','Welfare-based, technical degree','Check current degree guidelines','Specified eligible groups: orphans; wards of parents who died due to COVID-19; wards of armed forces/CAPF personnel martyred in action, subject to rules','All',NULL,NULL,'As per current AICTE notification; verify current amount.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per scheme','https://scholarships.gov.in/All-Scholarships','LEGACY_IMPORT'),(61,'Karnataka SSP Post-Matric Scholarship','Karnataka State Scholarship Portal / concerned department','STATE',NULL,'Karnataka domicile and relevant caste/category, income, course and admission conditions.','Karnataka domicile and relevant caste/category, income, course and admission conditions.','See scheme-specific criteria','Fee reimbursement and/or maintenance allowance as per department and category.',NULL,NULL,'Department/category-specific',NULL,'https://ssp.postmatric.karnataka.gov.in/','https://ssp.postmatric.karnataka.gov.in/','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Aadhaar, caste/category certificate, income certificate, previous marksheet, admission/college details, fee receipt, bank details, hostel certificate if applicable.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',17,'GOVERNMENT','Post-matric / fee support','BOTH ΓÇô','Eligible SC/ST/OBC/Backward Classes/minority/other notified groups depending on department','All',NULL,NULL,'Fee reimbursement and/or maintenance allowance as per department and category.','See scheme-specific criteria','Not separately confirmed','SCHOOL_AND_HIGHER','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Varies by scheme','https://ssp.postmatric.karnataka.gov.in/','LEGACY_IMPORT'),(62,'Post-Matric Scholarship for OBC / EBC / DNT Students (PM YASASVI-related schemes)','Ministry of Social Justice and Empowerment / State department','CENTRAL',NULL,'Must hold valid category certificate and satisfy family income, course and state rules.','Must hold valid category certificate and satisfy family income, course and state rules.','See scheme-specific criteria','Varies by category, course group and state implementation.',NULL,NULL,'Category/scheme-specific',NULL,'https://scholarships.gov.in/All-Scholarships','https://scholarships.gov.in/All-Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Caste/community certificate, income certificate, Aadhaar, marksheets, admission proof, fee receipt, bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',21,'GOVERNMENT','Post-matric welfare','BOTH ΓÇô','Notified OBC, EBC or DNT categories','All',NULL,NULL,'Varies by category, course group and state implementation.','See scheme-specific criteria','Not separately confirmed','SCHOOL_AND_HIGHER','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Usually subject to renewal rules','https://scholarships.gov.in/All-Scholarships','LEGACY_IMPORT'),(63,'Karnataka Social Welfare Department SC/ST Fee Reimbursement / Scholarship','Karnataka Social Welfare Department / SSP','STATE',NULL,'Karnataka domicile, valid caste and income certificates, eligible admission and fee structure.','Karnataka domicile, valid caste and income certificates, eligible admission and fee structure.','See scheme-specific criteria','Eligible tuition/other fee reimbursement and maintenance support as per rules.',NULL,NULL,'Department-specific',NULL,'https://ssp.postmatric.karnataka.gov.in/','https://ssp.postmatric.karnataka.gov.in/','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Caste certificate, income certificate, Aadhaar, admission order, fee receipt, previous marksheets, bank details, hostel proof if applicable.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',16,'GOVERNMENT','Fee reimbursement / post-matric support','BOTH ΓÇô','SC/ST students meeting state conditions','All',NULL,NULL,'Eligible tuition/other fee reimbursement and maintenance support as per rules.','See scheme-specific criteria','Not separately confirmed','SCHOOL_AND_HIGHER','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Yes, subject to renewal','https://ssp.postmatric.karnataka.gov.in/','LEGACY_IMPORT'),(64,'Post-Matric Scholarship for Students with Disabilities','Department of Empowerment of Persons with Disabilities / NSP','CENTRAL',NULL,'Disability percentage, income, course and institution conditions apply.','Disability percentage, income, course and institution conditions apply.','See scheme-specific criteria','As per current government notification.',NULL,NULL,'As per current notification',NULL,'https://scholarships.gov.in/All-Scholarships','https://scholarships.gov.in/All-Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Disability certificate, income certificate, Aadhaar, marksheets, admission proof, bank details and fee receipt.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',3,'GOVERNMENT','Post-matric welfare','BOTH ΓÇô','Students with benchmark disability meeting scheme conditions','All',NULL,NULL,'As per current government notification.','See scheme-specific criteria','Not separately confirmed','SCHOOL_AND_HIGHER','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per scheme','https://scholarships.gov.in/All-Scholarships','LEGACY_IMPORT'),(65,'Top Class Education Scheme for ST Students','Ministry of Tribal Affairs','CENTRAL',NULL,'Institution must be included in notified list; family income and admission criteria apply.','Institution must be included in notified list; family income and admission criteria apply.','See scheme-specific criteria','Tuition/academic support and allowances as per scheme.',NULL,NULL,'As per current notification',NULL,'https://scholarships.gov.in/All-Scholarships','https://tribal.nic.in/','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'ST certificate, income certificate, admission proof, marksheets, fee details, Aadhaar and bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',22,'GOVERNMENT','Merit / welfare-based higher education','BOTH ΓÇô','ST students meeting income and merit conditions','All',NULL,NULL,'Tuition/academic support and allowances as per scheme.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per scheme','https://tribal.nic.in/','LEGACY_IMPORT'),(66,'Post-Matric Scholarship for Minority Students','Ministry of Minority Affairs / State department','CENTRAL',NULL,'Community, income, marks, course and current-year scheme availability conditions apply.','Community, income, marks, course and current-year scheme availability conditions apply.','See scheme-specific criteria','As per current notification; verify whether scheme is active for 2026-27.',NULL,NULL,'As per current notification',NULL,'https://scholarships.gov.in/All-Scholarships','https://scholarships.gov.in/All-Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Minority/community proof if required, income certificate, marksheets, admission proof, Aadhaar, bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',20,'GOVERNMENT','Post-matric welfare','BOTH ΓÇô','Students from notified minority communities','All',NULL,NULL,'As per current notification; verify whether scheme is active for 2026-27.','See scheme-specific criteria','Not separately confirmed','SCHOOL_AND_HIGHER','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per scheme','https://scholarships.gov.in/All-Scholarships','LEGACY_IMPORT'),(67,'Prime Minister\'s Scholarship Scheme (PMSS) ΓÇô Wards/Widows of Ex-Servicemen','Kendriya Sainik Board / Ministry of Defence','CENTRAL',NULL,'Parent/service category, course, minimum marks and other KSB conditions apply.','Parent/service category, course, minimum marks and other KSB conditions apply.','See scheme-specific criteria','As per current KSB notification.',NULL,NULL,'As per current scheme',NULL,'https://ksb.gov.in/','https://scholarships.gov.in/All-Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Service/discharge certificate, dependent certificate, marksheets, admission proof, bank details, Aadhaar and other KSB forms.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',18,'GOVERNMENT','Welfare / merit-based','BOTH ΓÇô','Eligible wards/widows of ex-servicemen and specified personnel','All',NULL,NULL,'As per current KSB notification.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per scheme','https://scholarships.gov.in/All-Scholarships','LEGACY_IMPORT'),(68,'Karnataka ST and Defence Scholarship (BMSCE-listed)','Karnataka Government / relevant welfare or defence department','STATE',NULL,'The exact scheme name and criteria must be checked against the BMSCE-linked notice.','The exact scheme name and criteria must be checked against the BMSCE-linked notice.','See scheme-specific criteria','As per official notification.',NULL,NULL,'As per notice',NULL,'https://bmsce.ac.in/home/Scholarships','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Relevant category/service certificate, income proof if required, marksheets, admission proof, fee receipt, bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',15,'GOVERNMENT','State welfare scholarship','BOTH ΓÇô','ST students and/or eligible defence-dependent students, depending on notice','All',NULL,NULL,'As per official notification.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(69,'AICTE YASHASVI Scholarship','AICTE','CENTRAL',NULL,'Course/branch, institution, admission and category conditions must be checked in current guidelines.','Course/branch, institution, admission and category conditions must be checked in current guidelines.','See scheme-specific criteria','As per current AICTE notification.',NULL,NULL,'As per current notification',NULL,'https://www.aicte-india.org/','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Aadhaar, marksheets, admission proof, income/category certificate if required, bank details and institute verification.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',1,'GOVERNMENT','Technical education scholarship','KCET first-year','Students meeting notified category/course conditions','All',NULL,NULL,'As per current AICTE notification.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per scheme','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(70,'HDFC Bank Parivartan ECSS ΓÇô Undergraduate (Professional Courses)','HDFC Bank CSR / Buddy4Study','CENTRAL',NULL,'Preference to students facing personal/family crisis in past three years; recognized institution and current admission proof required.','Preference to students facing personal/family crisis in past three years; recognized institution and current admission proof required.','See scheme-specific criteria','Γé╣50,000 for professional UG courses under 2026-27 programme.',50000,50000,'Up to Γé╣2.5 lakh/year','Minimum 55%','https://www.parivartanecss.com/','https://www.parivartanecss.com/','OPEN',NULL,'2026-12-15','Existing workbook draft; academic year varies',NULL,'Photo, previous marksheet, identity proof, current admission proof/fee receipt/bonafide, bank passbook/cancelled cheque, income proof and crisis proof if applicable.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',10,'PRIVATE','Merit-cum-need / educational crisis support','BOTH ΓÇô','Indian students meeting academic, income and need criteria','All',250000,55,'Γé╣50,000 for professional UG courses under 2026-27 programme.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Multi-year support described; verify renewal terms','https://www.parivartanecss.com/','LEGACY_IMPORT'),(71,'IDFC FIRST Bank Engineering Scholarship Programme 2026ΓÇô30','IDFC FIRST Bank','CENTRAL',NULL,'Must be first-year BE/BTech student at an empanelled college; Aadhaar-linked mobile; exclusions apply.','Must be first-year BE/BTech student at an empanelled college; Aadhaar-linked mobile; exclusions apply.','See scheme-specific criteria','Up to Γé╣1 lakh/year for up to four years, subject to actual fee and renewal rules.',100000,100000,'Up to Γé╣6 lakh/year',NULL,'https://www.idfcfirst.bank.in/csr-activities/educational-initiatives/engineering-scholarship-program','https://www.buddy4study.com/','CLOSED','2026-08-20','2026-09-20','Existing workbook draft; academic year varies',NULL,'Income proof, Class 10/12 marksheets, admission proof, fee details, Aadhaar-linked mobile and other portal-requested documents.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',12,'PRIVATE','Need-based engineering scholarship','KCET first-year','Indian citizens meeting income and empanelled-college conditions','All',600000,NULL,'Up to Γé╣1 lakh/year for up to four years, subject to actual fee and renewal rules.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','Yes, up to programme duration','https://www.buddy4study.com/','LEGACY_IMPORT'),(72,'WIE India Scholarship / IEEE India Philanthropy ΓÇô Quest Global support','IEEE India Philanthropy / Quest Global','CENTRAL',NULL,'Programme has supported women engineering students; exact current cohort, income and entry-year criteria must be verified.','Programme has supported women engineering students; exact current cohort, income and entry-year criteria must be verified.','See scheme-specific criteria','Past BMSCE award reported at Γé╣50,000 plus learning platform and mentoring; current award may differ.',50000,50000,'As per current call',NULL,'https://india.ieee.org/wie-india-scholarship/','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Academic records, income proof, admission proof, identity proof and any family-background documents requested.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',13,'PRIVATE','Women-in-engineering financial and mentoring support','BOTH ΓÇô','Women engineering students meeting financial/background criteria','Female only',NULL,NULL,'Past BMSCE award reported at Γé╣50,000 plus learning platform and mentoring; current award may differ.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(73,'Sitaram Jindal Foundation Scholarship','Sitaram Jindal Foundation','CENTRAL',NULL,'Eligibility varies by course, marks, income, institution and other scholarship support.','Eligibility varies by course, marks, income, institution and other scholarship support.','See scheme-specific criteria','Monthly assistance varies by course/category; verify current schedule.',NULL,NULL,'As per foundation category rules',NULL,'https://www.sitaramjindalfoundation.org/','https://www.sitaramjindalfoundation.org/','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Marksheets, income certificate, admission/bonafide certificate, fee details, identity proof, bank details and required foundation forms.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',24,'PRIVATE','Merit-cum-means','BOTH ΓÇô','Students from economically weaker backgrounds','All',NULL,NULL,'Monthly assistance varies by course/category; verify current schedule.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per foundation rules','https://www.sitaramjindalfoundation.org/','LEGACY_IMPORT'),(74,'Sri S. Nijalingappa Scholarship','Trust / BMSCE-listed scholarship','CENTRAL',NULL,'Current criteria are not fully confirmed from public summary; obtain official notice from BMSCE.','Current criteria are not fully confirmed from public summary; obtain official notice from BMSCE.','See scheme-specific criteria','As per annual notification.',NULL,NULL,'As per notice',NULL,'https://bmsce.ac.in/home/Scholarships','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Previous marksheets, income proof if required, admission proof, fee receipt, identity proof and bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',26,'PRIVATE','Trust scholarship','BOTH ΓÇô','As specified by trust','As per notice',NULL,NULL,'As per annual notification.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(75,'Shri S. Nijlingappa Nidhi Scholarship','Trust / BMSCE-listed scholarship','CENTRAL',NULL,'Obtain exact eligibility and award details from current official notice.','Obtain exact eligibility and award details from current official notice.','See scheme-specific criteria','As per annual notification.',NULL,NULL,'As per notice',NULL,'https://bmsce.ac.in/home/Scholarships','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Marksheets, income proof if required, admission proof, fee receipt, identity proof and bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',26,'PRIVATE','Trust scholarship','BOTH ΓÇô','As specified by trust','As per notice',NULL,NULL,'As per annual notification.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(76,'J. T. Viswanathan Educational Trust Scholarship','J. T. Viswanathan Educational Trust / BMSCE','CENTRAL',NULL,'Annual eligibility criteria and selection process need confirmation from official notice.','Annual eligibility criteria and selection process need confirmation from official notice.','See scheme-specific criteria','As per trust notification.',NULL,NULL,'As per notice',NULL,'https://bmsce.ac.in/home/Scholarships','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Academic records, income proof if required, admission proof, fee receipt, identity proof and bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',14,'PRIVATE','Educational trust support','BOTH ΓÇô','As specified by trust','As per notice',NULL,NULL,'As per trust notification.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(77,'DevOn ΓÇô PANKH Scholarship Programme','DevOn / BMSCE-listed programme','CENTRAL',NULL,'Current programme criteria, income limit and eligible entry year need verification.','Current programme criteria, income limit and eligible entry year need verification.','See scheme-specific criteria','As per current programme notice.',NULL,NULL,'As per notice',NULL,'https://bmsce.ac.in/home/Scholarships','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Marksheets, income proof if required, admission proof, fee receipt, identity proof and bank details.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',8,'PRIVATE','Corporate / private scholarship','BOTH ΓÇô','As specified by programme','As per notice',NULL,NULL,'As per current programme notice.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(78,'Huawei Scholarship for Excellence','Huawei / BMSCE-listed programme','CENTRAL',NULL,'Current eligible courses, institutions, academic and income criteria require confirmation.','Current eligible courses, institutions, academic and income criteria require confirmation.','See scheme-specific criteria','As per current call.',NULL,NULL,'As per notice',NULL,'https://bmsce.ac.in/home/Scholarships','https://bmsce.ac.in/home/Scholarships','UNKNOWN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Academic records, admission proof, identity proof and any documents listed in current call.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',11,'PRIVATE','Corporate scholarship','BOTH ΓÇô','As specified by programme','As per notice',NULL,NULL,'As per current call.','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','To be verified','https://bmsce.ac.in/home/Scholarships','LEGACY_IMPORT'),(79,'SDEF India Scholarship Programme 2026ΓÇô27','Swami Dayanand Education Foundation','CENTRAL',NULL,'Admission to eligible professional course/institution; current income and academic criteria apply.','Admission to eligible professional course/institution; current income and academic criteria apply.','See scheme-specific criteria','Up to Γé╣50,000 (India scholarship page; confirm current award category).',50000,50000,'As per current call',NULL,'https://www.swamidayanand.org/','https://www.swamidayanand.org/','OPEN',NULL,NULL,'Existing workbook draft; academic year varies',NULL,'Academic marksheets, income proof, admission proof, identity proof, bank details and documents requested in application.','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',25,'PRIVATE','Merit-cum-means','KCET first-year','Talented students from underprivileged/low-income backgrounds','All; 30% of total scholarships reserved for women per foundation page',NULL,NULL,'Up to Γé╣50,000 (India scholarship page; confirm current award category).','See scheme-specific criteria','Not separately confirmed','HIGHER_EDUCATION','TO_BE_REVERIFIED','To be re-verified',NULL,'Imported from original \'Filled Scholarship Data\' sheet without changing its 17 source columns.','As per current programme','https://www.swamidayanand.org/','LEGACY_IMPORT'),(80,'Financial Assistance for Education to the Wards of Beedi/Cine/IOMC/LSDM Workers ΓÇô Pre-Matric','Ministry of Labour & Employment, Government of India','CENTRAL',NULL,'Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.','Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.','Classes IΓÇôX','Class IΓÇôIV: Γé╣1,000/year; Class VΓÇôVIII: Γé╣1,500/year; Class IXΓÇôX: Γé╣2,000/year. Amounts subject to scheme rules and budget.',1000,2000,'Γé╣2,52,000 per year',NULL,'https://scholarships.gov.in/','https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf','CLOSED',NULL,'2026-10-31','AY 2026-27; confirm each cycle','2026-12-11','See current official scheme guidelines / portal','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 18:30:00',19,'GOVERNMENT','Welfare-based; pre-matric','Not applicable','Dependent child of an eligible Beedi/Cine/IOMC/LSDM/Mica worker; parent/guardian generally needs at least 6 months\' service','All genders (confirm portal rules)',252000,NULL,'Class IΓÇôIV: Γé╣1,000/year; Class VΓÇôVIII: Γé╣1,500/year; Class IXΓÇôX: Γé╣2,000/year. Amounts subject to scheme rules and budget.','Classes IΓÇôX','Class I (class-specific benefit; check current portal)','SCHOOL','TO_BE_REVERIFIED','Official source located; verify current-year rules before eligibility decision','S07','Official labour ministry guideline gives worker conditions, income ceiling and class-wise amounts. The NSP listing labels a separate Pre-Matric scheme. Do not treat this as a general scholarship for all students.','Renewal / continuation as per scheme','https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf','SCHOOL_IMPORT'),(81,'Financial Assistance for Education to the Wards of Beedi/Cine/IOMC/LSDM Workers ΓÇô Post-Matric','Ministry of Labour & Employment, Government of India','CENTRAL',NULL,'Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.','Regular student in a recognised government/government-aided institution; previous qualifying exam passed in first attempt; worker identity and income evidence required.','Class XIΓÇôXII and eligible post-secondary courses','Class XIΓÇôXII: Γé╣3,000/year; ITI/Polytechnic/Degree: amounts differ by course; professional courses may have higher assistance. Confirm exact course amount in current guideline.',3000,3000,'Γé╣2,52,000 per year',NULL,'https://scholarships.gov.in/','https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf','OPEN',NULL,'2026-12-31','AY 2026-27; confirm each cycle','2026-12-11','See current official scheme guidelines / portal','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',19,'GOVERNMENT','Welfare-based; post-matric','Not applicable','Dependent child of an eligible Beedi/Cine/IOMC/LSDM/Mica worker; parent/guardian generally needs at least 6 months\' service','All genders (confirm portal rules)',252000,NULL,'Class XIΓÇôXII: Γé╣3,000/year; ITI/Polytechnic/Degree: amounts differ by course; professional courses may have higher assistance. Confirm exact course amount in current guideline.','Class XIΓÇôXII and eligible post-secondary courses','Class XI / first eligible post-matric course','SCHOOL_AND_HIGHER','TO_BE_REVERIFIED','Official source located; verify current-year rules before eligibility decision','S07','Official guideline lists Γé╣3,000/year for Classes XIΓÇôXII and separate amounts for ITI, Polytechnic, degree and professional courses. Not available to all students; worker-family condition applies.','Renewal / continuation as per scheme','https://scholarships.gov.in/public/schemeGuidelines/Labour_Ministry_Guidelines_of_scholarhsips%20schemes.pdf','SCHOOL_IMPORT'),(82,'National Means-cum-Merit Scholarship Scheme (NMMSS / NMMS)','Department of School Education & Literacy, Ministry of Education','CENTRAL',NULL,'Fresh selection at Class VIII stage for scholarship from Class IX; regular students in Government/Government-aided/Local Body schools; selection test (MAT and SAT). Renewal/continuation conditions apply. Older guideline documents show different income/amount values, so use the current-year notification.','Fresh selection at Class VIII stage for scholarship from Class IX; regular students in Government/Government-aided/Local Body schools; selection test (MAT and SAT). Renewal/continuation conditions apply. Older guideline documents show different income/amount values, so use the current-year notification.','Fresh award from Class IX; continuation through Classes IXΓÇôXII','Γé╣12,000/year as stated in MoE Annual Report 2024-25; confirm current sanction and rules',12000,12000,'Γé╣3,50,000 per year (MoE Annual Report 2024-25; confirm AY 2026-27 notification)',NULL,'https://scholarships.gov.in/','https://www.education.gov.in/sites/upload_files/mhrd/files/document-reports/MoE_AR_En.pdf','CLOSED',NULL,'2026-11-15','AY 2026-27; confirm each cycle','2026-12-11','See current official scheme guidelines / portal','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',5,'GOVERNMENT','Merit-cum-means','Not applicable','Meritorious students from economically weaker families; state quota and reservation rules apply','All genders',350000,NULL,'Γé╣12,000/year as stated in MoE Annual Report 2024-25; confirm current sanction and rules','Fresh award from Class IX; continuation through Classes IXΓÇôXII','Class IX (selection test at Class VIII stage)','SCHOOL','TO_BE_REVERIFIED','Official source located; verify current-year rules before eligibility decision','S04','Use the latest available MoE Annual Report for the Γé╣3.5 lakh and Γé╣12,000 figures; older scheme PDF contains earlier figures (Γé╣1.5 lakh / Γé╣6,000). This record is deliberately flagged for current-year verification.','Renewal / continuation as per scheme','https://www.education.gov.in/sites/upload_files/mhrd/files/document-reports/MoE_AR_En.pdf','SCHOOL_IMPORT'),(83,'PM YASASVI ΓÇô Top Class School Education for OBC, EBC and DNT Students','Department of Social Justice & Empowerment, Government of India','CENTRAL',NULL,'Only students in identified Top Class Schools; selection by merit using previous-class marks and state/class-wise slots. Scheme supports education from Class IX through Class XII. Confirm current entry classes and Karnataka-specific availability from AY notification.','Only students in identified Top Class Schools; selection by merit using previous-class marks and state/class-wise slots. Scheme supports education from Class IX through Class XII. Confirm current entry classes and Karnataka-specific availability from AY notification.','Classes IXΓÇôXII','Financial support as per current scheme guidelines and approved school fee limits; verify current-year amount',NULL,NULL,'Less than Γé╣2,50,000 per year',NULL,'https://scholarships.gov.in/','https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf','CLOSED',NULL,'2026-11-30','AY 2026-27; confirm each cycle','2026-12-11','See current official scheme guidelines / portal','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',6,'GOVERNMENT','Merit-based; top-class school','Not applicable','OBC, EBC and DNT students studying in schools identified/shortlisted under the scheme','All genders; scheme guidelines reserve at least 30% of slots for girls',250000,NULL,'Financial support as per current scheme guidelines and approved school fee limits; verify current-year amount','Classes IXΓÇôXII','Fresh entry / selection points may be Class IX and XI; verify current slot notice','SCHOOL','TO_BE_REVERIFIED','Official source located; verify current-year rules before eligibility decision','S05','Do not show as universally available to all OBC/EBC/DNT students: school must be on the approved Top Class School list. Check NSP and Ministry notices for Karnataka.','Renewal / continuation as per scheme','https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf','SCHOOL_IMPORT'),(84,'Pre-Matric Scholarship for OBC, EBC and DNT Students','Department of Social Justice & Empowerment; implemented by State/UT','CENTRAL',NULL,'Guideline describes students in Classes IX and X studying full-time in Government schools; domicile/state implementation and valid category certificate required. Confirm Karnataka implementation and current portal route.','Guideline describes students in Classes IX and X studying full-time in Government schools; domicile/state implementation and valid category certificate required. Confirm Karnataka implementation and current portal route.','Classes IXΓÇôX','Not entered here; verify current State/UT rate and notification',NULL,NULL,'Γé╣2,50,000 per year',NULL,'https://scholarships.gov.in/','https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf','UNKNOWN',NULL,NULL,'AY 2026-27; confirm each cycle','2026-12-11','See current official scheme guidelines / portal','Imported from the project workbook. Verification status: To be re-verified. Confirm current-year details on the official page before applying.','ACTIVE','2026-12-11 17:51:24','2026-12-11 17:51:24',7,'GOVERNMENT','Centrally sponsored; pre-matric','Not applicable','OBC, EBC and DNT students (as defined in scheme; categories not covered under SC/ST/OBC as specified in guideline)','All genders',250000,NULL,'Not entered here; verify current State/UT rate and notification','Classes IXΓÇôX','Class IX','SCHOOL','TO_BE_REVERIFIED','Official source located; verify current-year rules before eligibility decision','S05','The Ministry guideline is the source for Classes IX-X, government-school condition and income ceiling. State implementation details and current availability must be checked.','Renewal / continuation as per scheme','https://socialjustice.gov.in/social-audit/public/schemesdoc/PM_Yasasvi_scheme.pdf','SCHOOL_IMPORT');
/*!40000 ALTER TABLE `scholarships` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `states`
--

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

--
-- Dumping data for table `states`
--

LOCK TABLES `states` WRITE;
/*!40000 ALTER TABLE `states` DISABLE KEYS */;
INSERT INTO `states` VALUES (1,'All India','ALL_INDIA'),(2,'Andaman and Nicobar Islands','UT'),(3,'Andhra Pradesh','STATE'),(4,'Arunachal Pradesh','STATE'),(5,'Assam','STATE'),(6,'Bihar','STATE'),(7,'Chandigarh','UT'),(8,'Chhattisgarh','STATE'),(9,'Dadra and Nagar Haveli and Daman and Diu','UT'),(10,'Delhi','UT'),(11,'Goa','STATE'),(12,'Gujarat','STATE'),(13,'Haryana','STATE'),(14,'Himachal Pradesh','STATE'),(15,'Jammu and Kashmir','UT'),(16,'Jharkhand','STATE'),(17,'Karnataka','STATE'),(18,'Kerala','STATE'),(19,'Ladakh','UT'),(20,'Lakshadweep','UT'),(21,'Madhya Pradesh','STATE'),(22,'Maharashtra','STATE'),(23,'Manipur','STATE'),(24,'Meghalaya','STATE'),(25,'Mizoram','STATE'),(26,'Nagaland','STATE'),(27,'Odisha','STATE'),(28,'Puducherry','UT'),(29,'Punjab','STATE'),(30,'Rajasthan','STATE'),(31,'Sikkim','STATE'),(32,'Tamil Nadu','STATE'),(33,'Telangana','STATE'),(34,'Tripura','STATE'),(35,'Uttar Pradesh','STATE'),(36,'Uttarakhand','STATE'),(37,'West Bengal','STATE');
/*!40000 ALTER TABLE `states` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `student_searches`
--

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
) ENGINE=InnoDB AUTO_INCREMENT=49 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `student_searches`
--

LOCK TABLES `student_searches` WRITE;
/*!40000 ALTER TABLE `student_searches` DISABLE KEYS */;
/*!40000 ALTER TABLE `student_searches` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `user_sessions`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `user_sessions` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `user_id` int NOT NULL,
  `token_hash` char(64) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `expires_at` datetime NOT NULL,
  `last_used_at` datetime DEFAULT NULL,
  `revoked_at` datetime DEFAULT NULL,
  `user_agent` varchar(255) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_sessions_token_hash` (`token_hash`),
  KEY `idx_sessions_user` (`user_id`),
  KEY `idx_sessions_expiry` (`expires_at`),
  CONSTRAINT `fk_sessions_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `user_sessions`
--

LOCK TABLES `user_sessions` WRITE;
/*!40000 ALTER TABLE `user_sessions` DISABLE KEYS */;
/*!40000 ALTER TABLE `user_sessions` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `id` int NOT NULL AUTO_INCREMENT,
  `full_name` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `provider` enum('LOCAL','GOOGLE','BOTH') NOT NULL DEFAULT 'LOCAL',
  `google_id` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `email` (`email`),
  UNIQUE KEY `uq_users_google_id` (`google_id`)
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary view structure for view `v_active_applications`
--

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

--
-- Temporary view structure for view `v_scholarship_overview`
--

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

--
-- Dumping routines for database 'scholarship_db'
--

--
-- Final view structure for view `v_active_applications`
--

/*!50001 DROP VIEW IF EXISTS `v_active_applications`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_active_applications` AS select `scholarships`.`id` AS `id`,`scholarships`.`name` AS `name`,`scholarships`.`provider_name` AS `provider_name`,`scholarships`.`application_open_date` AS `application_open_date`,`scholarships`.`application_deadline` AS `application_deadline`,`scholarships`.`verification_status` AS `verification_status`,`scholarships`.`last_verified_date` AS `last_verified_date` from `scholarships` where ((`scholarships`.`status` = 'ACTIVE') and (`scholarships`.`application_status` = 'OPEN')) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_scholarship_overview`
--

/*!50001 DROP VIEW IF EXISTS `v_scholarship_overview`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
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

-- Dump completed on 2026-12-13 13:24:17

-- ===== Migration 006 (additive) =====
-- =====================================================================
-- Migration 006: Personalized Student Dashboard & Complete Relational Schema
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- Preserves all existing tables, rows, triggers, and constraints.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Institutions table (referenced by Student/users profile)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS institutions (
    id INT NOT NULL AUTO_INCREMENT,
    name VARCHAR(180) NOT NULL,
    institution_type ENUM('GOVERNMENT','AIDED','PRIVATE','OTHER') NOT NULL DEFAULT 'OTHER',
    location VARCHAR(120) DEFAULT NULL,
    created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_institutions_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO institutions (name, institution_type, location) VALUES
    ('Government School / PU College', 'GOVERNMENT', 'Karnataka'),
    ('Government-Aided School / College', 'AIDED', 'Karnataka'),
    ('Government Polytechnic / ITI', 'GOVERNMENT', 'Karnataka'),
    ('BMS College of Engineering (BMSCE)', 'AIDED', 'Bengaluru, Karnataka'),
    ('University Visvesvaraya College of Engineering (UVCE)', 'GOVERNMENT', 'Bengaluru, Karnataka'),
    ('Other Recognised Institution', 'OTHER', 'India');

-- ---------------------------------------------------------------------
-- 2. Extend users table for Student Profile + Admin Role
-- ---------------------------------------------------------------------
ALTER TABLE users
    ADD COLUMN role ENUM('STUDENT','ADMIN') NOT NULL DEFAULT 'STUDENT' AFTER provider,
    ADD COLUMN phone VARCHAR(20) DEFAULT NULL AFTER role,
    ADD COLUMN education_level_id INT DEFAULT NULL AFTER phone,
    ADD COLUMN institution_id INT DEFAULT NULL AFTER education_level_id,
    ADD COLUMN course VARCHAR(120) DEFAULT NULL AFTER institution_id,
    ADD COLUMN current_class VARCHAR(60) DEFAULT NULL AFTER course,
    ADD COLUMN category VARCHAR(50) DEFAULT NULL AFTER current_class,
    ADD COLUMN state_name VARCHAR(80) DEFAULT NULL AFTER category,
    ADD CONSTRAINT fk_users_education_level
        FOREIGN KEY (education_level_id) REFERENCES education_levels(id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    ADD CONSTRAINT fk_users_institution
        FOREIGN KEY (institution_id) REFERENCES institutions(id)
        ON DELETE SET NULL ON UPDATE CASCADE;

-- ---------------------------------------------------------------------
-- 3. Required Documents + Many-to-Many Scholarship_Documents
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS required_documents (
    id INT NOT NULL AUTO_INCREMENT,
    document_name VARCHAR(120) NOT NULL,
    description VARCHAR(300) DEFAULT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_required_documents_name (document_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS scholarship_documents (
    scholarship_id INT NOT NULL,
    document_id INT NOT NULL,
    mandatory TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (scholarship_id, document_id),
    KEY idx_sd_document (document_id),
    CONSTRAINT fk_sd_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE,
    CONSTRAINT fk_sd_document
        FOREIGN KEY (document_id) REFERENCES required_documents(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT IGNORE INTO required_documents (document_name, description) VALUES
    ('Income Certificate', 'Valid family annual income certificate issued by a competent authority'),
    ('Caste / Category Certificate', 'Valid SC/ST/OBC/EWS/Minority certificate where applicable'),
    ('Previous Year Marksheet', 'Latest qualifying examination marks card or scorecard'),
    ('Admission / Bonafide Proof', 'Current year admission letter, fee receipt, or college bonafide certificate'),
    ('Bank Passbook Copy', 'Student bank account passbook for DBT scholarship transfer'),
    ('Disability Certificate', 'Official UDID / benchmark disability certificate where applicable'),
    ('Entrance Rank / Counselling Letter', 'KCET/DCET/JEE/NEET/CLAT rank card or seat allotment letter'),
    ('Worker Identity Certificate', 'Official Beedi/Cine/IOMC/LSDM worker ID where applicable');

-- Link normalized documents from existing scholarships.required_documents text
INSERT IGNORE INTO scholarship_documents (scholarship_id, document_id, mandatory)
SELECT s.id, d.id, 1
FROM scholarships s
JOIN required_documents d
  ON (d.document_name = 'Income Certificate' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%income%')
  OR (d.document_name = 'Caste / Category Certificate' AND (LOWER(COALESCE(s.required_documents, '')) LIKE '%caste%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%category%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%minority%'))
  OR (d.document_name = 'Previous Year Marksheet' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%mark%')
  OR (d.document_name = 'Admission / Bonafide Proof' AND (LOWER(COALESCE(s.required_documents, '')) LIKE '%admission%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%bonafide%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%fee%'))
  OR (d.document_name = 'Bank Passbook Copy' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%bank%')
  OR (d.document_name = 'Disability Certificate' AND LOWER(COALESCE(s.required_documents, '')) LIKE '%disability%')
  OR (d.document_name = 'Entrance Rank / Counselling Letter' AND (LOWER(COALESCE(s.required_documents, '')) LIKE '%rank%' OR LOWER(COALESCE(s.required_documents, '')) LIKE '%counselling%'))
  OR (d.document_name = 'Worker Identity Certificate' AND LOWER(COALESCE(s.eligibility_text, '')) LIKE '%beedi%');

-- ---------------------------------------------------------------------
-- 4. Saved Scholarships (Many-to-Many: users <-> scholarships)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS saved_scholarships (
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    saved_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, scholarship_id),
    KEY idx_saved_scholarship (scholarship_id),
    CONSTRAINT fk_saved_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_saved_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 5. Eligibility Results (persisted per-student eligibility checks)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS eligibility_results (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    eligibility_status ENUM('ELIGIBLE','NEEDS_MORE_INFO','NOT_ELIGIBLE') NOT NULL,
    reason VARCHAR(500) NOT NULL,
    checked_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_er_user_checked (user_id, checked_at),
    KEY idx_er_scholarship (scholarship_id),
    CONSTRAINT fk_er_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_er_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 6. Scholarship Reminders (deadline tracking per student)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS scholarship_reminders (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    reminder_date DATE NOT NULL,
    reminder_status ENUM('PENDING','SENT','DISMISSED') NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_user_scholarship_reminder (user_id, scholarship_id),
    KEY idx_rem_date (reminder_date),
    CONSTRAINT fk_rem_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_rem_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- 7. Views, Stored Function, and Stored Procedure
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_upcoming_deadlines AS
SELECT s.id,
       s.name,
       s.provider_name,
       s.government_category,
       s.application_status,
       s.application_deadline,
       DATEDIFF(s.application_deadline, CURDATE()) AS days_remaining,
       s.verification_status,
       s.application_url
FROM scholarships s
WHERE s.status = 'ACTIVE'
  AND s.application_deadline IS NOT NULL
  AND s.application_deadline >= CURDATE()
ORDER BY s.application_deadline ASC;

CREATE OR REPLACE VIEW v_category_scholarship_counts AS
SELECT c.id AS category_id,
       c.name AS category_name,
       c.description,
       COUNT(DISTINCT s.id) AS scholarship_count
FROM categories c
LEFT JOIN scholarship_categories sc ON sc.category_id = c.id
LEFT JOIN scholarships s ON s.id = sc.scholarship_id AND s.status = 'ACTIVE'
GROUP BY c.id, c.name, c.description
ORDER BY scholarship_count DESC, c.name ASC;

DROP FUNCTION IF EXISTS fn_days_until_deadline;
DROP PROCEDURE IF EXISTS sp_get_student_dashboard_summary;

DELIMITER $$

CREATE FUNCTION fn_days_until_deadline(p_deadline DATE)
RETURNS INT
DETERMINISTIC
NO SQL
BEGIN
    IF p_deadline IS NULL THEN
        RETURN NULL;
    END IF;
    RETURN DATEDIFF(p_deadline, CURDATE());
END$$

CREATE PROCEDURE sp_get_student_dashboard_summary(IN p_user_id INT)
READS SQL DATA
BEGIN
    SELECT
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE') AS total_scholarships,
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE' AND government_category = 'GOVERNMENT') AS government_scholarships,
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE' AND government_category = 'PRIVATE') AS private_scholarships,
        (SELECT COUNT(*) FROM saved_scholarships WHERE user_id = p_user_id) AS saved_scholarships,
        (SELECT COUNT(*) FROM scholarships WHERE status = 'ACTIVE' AND application_deadline IS NOT NULL AND application_deadline >= CURDATE()) AS upcoming_deadlines,
        (SELECT COUNT(*) FROM eligibility_results WHERE user_id = p_user_id) AS checks_recorded;
END$$

DELIMITER ;

-- ===== Migration 007 (additive) =====
-- =====================================================================
-- Migration 007: Deadline Notifications, Push Subscriptions & Indexes
-- Target: MySQL 8.0 (local scholarship_db and Aiven defaultdb)
-- =====================================================================

-- 1. Notification preferences on users
ALTER TABLE users
    ADD COLUMN notifications_enabled TINYINT(1) NOT NULL DEFAULT 1 AFTER state_name,
    ADD COLUMN remind_7_days TINYINT(1) NOT NULL DEFAULT 1 AFTER notifications_enabled,
    ADD COLUMN remind_3_days TINYINT(1) NOT NULL DEFAULT 1 AFTER remind_7_days,
    ADD COLUMN remind_1_day TINYINT(1) NOT NULL DEFAULT 1 AFTER remind_3_days;

-- 2. Browser / mobile Web Push subscriptions (VAPID)
CREATE TABLE IF NOT EXISTS push_subscriptions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    endpoint VARCHAR(500) NOT NULL,
    p256dh VARCHAR(255) NOT NULL,
    auth_key VARCHAR(255) NOT NULL,
    user_agent VARCHAR(255) DEFAULT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_push_endpoint (endpoint),
    KEY idx_push_user (user_id),
    CONSTRAINT fk_push_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3. Notification history & deduplication table
CREATE TABLE IF NOT EXISTS notifications (
    id BIGINT NOT NULL AUTO_INCREMENT,
    user_id INT NOT NULL,
    scholarship_id INT NOT NULL,
    reminder_interval INT NOT NULL,
    title VARCHAR(180) NOT NULL,
    message VARCHAR(500) NOT NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    push_sent TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_notif_dedup (user_id, scholarship_id, reminder_interval),
    KEY idx_notif_user_read (user_id, is_read, created_at),
    CONSTRAINT fk_notif_user
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_scholarship
        FOREIGN KEY (scholarship_id) REFERENCES scholarships(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4. Performance indexes for frequent queries
CREATE INDEX idx_scholarships_status_deadline ON scholarships (status, application_deadline);
CREATE INDEX idx_scholarships_status_gov ON scholarships (status, government_category);


-- =============================================================
-- CAPTURED WEBSITE SQL OPERATIONS (APP-ONLY, REDACTED/PARAMETERIZED)
-- This section is populated automatically by the backend when you download/export:
--   GET /api/admin/sql-log/export  (admin login required)
-- The backend stores each captured operation in MySQL table sql_query_log (Aiven/MySQL),
-- so records persist across backend restarts/redeployments.
-- Downloading the export returns the latest complete_website_queries.sql content.
-- Note: SQL values/parameters are NOT logged (no passwords, hashes, tokens, or sensitive personal data).
-- =============================================================

-- No captured app SQL operations exported yet.
-- After running database/migrate_009_sql_query_log.sql on Aiven and using the website,
-- download /api/admin/sql-log/export to get this file with captured entries.
