[Group15_README.md](https://github.com/user-attachments/files/35738939/Group15_README.md)
## Data Cleaning and Quality Control

### 1. Overview of the Data Cleaning Script

DataCleaning.R is the R script used to clean, standardise and quality check the data provided by the IMPC before importing it into the database. The script has three main purposes. Firstly, it reads the raw experimental files, which come as one CSV file per analysis, standardises their values and checks each of them against the IMPC SOP. Secondly, it combines the cleaned files into a single table and assigns to each record a quality control status, which can be PASS, FAIL or FLAGGED. Lastly, it cleans the five additional datasets (bespokeTask.txt, chrom1.txt, Disease_information.txt, IMPC_parameter_description.txt and IMPC_procedure.txt).

The original files are never overwritten. Raw data, cleaned data and QC results are all saved separately, in order to be able to compare the original and the processed versions of the data.

### 2. Requirements and Inputs

The script requires R and the tidyverse package, together with tidyr, which are both loaded at the top of the script.

The IMPC SOP (IMPC_SOP_2026.csv) provides the field names and the minimum and maximum lengths allowed for each field. The raw experimental data is stored in a folder of CSV files, one for each analysis, where every file is organised in two columns (field and value) with one field per line. The remaining inputs are the five supporting datasets: the bespoke human phenotype data (bespokeTask.txt), the chromosome 1 transcript and exon data (chrom1.txt), the human disease data (Disease_information.txt), the IMPC parameter descriptions (IMPC_parameter_description.txt) and the IMPC procedure information (IMPC_procedure.txt).

Before running the script, the file paths need to be updated. The raw data folder (`files`) and the output folder (`clean_data`) are set to locations on the original author's computer, while all the other files are read from the current R working directory.

### 3. Output Files

The first output is dirty_dataDF.csv, which contains all the raw experimental files combined into one table, together with a `flagged` column. This represents the uncleaned version of the data. The cleaned version of every individual experimental file is saved in the clean_data folder, using the same field and value layout as the originals. These cleaned files are then combined into clean_dataDF.csv, which has one row per analysis and a QC `status` column, while the status of each single file is also saved separately in QC_results.csv.

The five additional datasets are saved as bespoke_task_clean.csv, chrom1_clean.csv, disease_info_clean.csv, IMPC_parameter_description_clean.csv and IMPC_procedure_clean.csv.

### 4. Cleaning Process

#### 4.1. Loading the IMPC SOP Rules

The first step of the script was to read the SOP file in order to obtain the field names and the minimum and maximum lengths allowed for each of them. These are stored as variables (for example `genesym_Min` and `genesym_Max`) and are reused later in the QC step.

Three limits were not taken from the SOP file and were instead set manually in the script: the length of analysis_id (12 characters), the maximum length of strain_name (26) and the maximum length of the LacZ values (20). This was due to a clash between them and what was reported in the remarks section and the experimental files, therefore we decided to follow the remarks explanations, since they matched with the instances present in the csv files. 

#### 4.2. Reading the Raw Files

Each raw file is read line by line. Blank lines and quotation marks are removed, every line is split into a field name and a value at the first comma, with empty values or "NA" being converted to NA. We also specified to ignore hidden system files starting with `._`.

The first file is used as a template for the correct list of field names, since manual inspection demonstrated that it contained all correct field names. For all the other files, the values are matched to this template by comparing simplified field names, which means written in lower case and with all non-alphanumeric characters removed. In this way fields with different capitalisation, spacing or punctuation are still matched to the right field and fields appearing in a different order are placed back in the correct one.

#### 4.3. Flagging Files with Incorrect Field Names

Any file whose field names do not match the template, after simplification, is added to a list of flagged files. These files are still cleaned, but they receive the status FLAGGED at the end so that they can be filtered out if needed.

All the raw files are combined into dirty_dataDF.csv, together with the file name and the flagged column, before any cleaning takes place.

#### 4.4. Standardising the Values

Each file is cleaned field by field, after removing leading and trailing whitespace. The strain_name values are matched to a list of 9 accepted strain names, and the mouse_life_stage values to a list of 7 accepted life stages (for example E12.5, Early adult and Late adult). In the same way, all the fields starting with `lacz_` are matched to 6 accepted values: No data, ambiguous, expression, imageOnly, no expression and tissue not available. For these three fields the matching ignores capitalisation and punctuation. Values that still do not match an accepted one are left unchanged, so they fail the QC checks rather than being guessed.

For gene_symbol, all special characters are removed and the first letter is capitalised, with the rest in lower case. For parameter_stable_id, special characters and spaces are removed. Lastly, when the allele_symbol contains a `<` and a gene symbol is available, the allele is rebuilt in the form `GeneSymbol<allele>`. Special characters, underscores, hyphens and spaces are removed and the labels KOMP, EUCOMM and NCOM are put in brackets, for example `(KOMP)`.

### 5. Quality Control Checks

Every cleaned file is tested with 10 checks based on the IMPC SOP. These verify that analysis_id, gene_accession_id, gene_symbol, parameter_stable_id and parameter_name are present and have an allowed length. The strain_name and mouse_life_stage also have to be present, within the allowed length and included in their lists of accepted values. The p_value has to be numeric and between the minimum and maximum set by the SOP. The allele_symbol has to be within the allowed length, start with the gene symbol and have correctly matched brackets. Finally, all the LacZ fields have to be present, within the allowed length and included in the accepted values.

A file receives the status PASS only when all 10 checks are passed, while files failing at least one check receive the status FAIL. Files that were flagged for having incorrect field names are always given the status FLAGGED, even if they pass all 10 checks. The status of each file is saved in QC_results.csv and added to the combined clean dataset.

### 6. Combining the Cleaned Experimental Data

The cleaned files are read back in and combined into a wide table with one row per file, where the fields become columns and the QC status is added from QC_results.csv.

Duplicate analyses were removed using analysis_id. The rows are first sorted so that the most complete records, meaning those with the fewest missing values, come first and only the first row for each analysis_id is kept. Rows with a missing analysis_id are not considered duplicates and are therefore kept. The final table is saved as clean_dataDF.csv.

### 7. Cleaning the Supporting Datasets

The five supporting datasets (bespokeTask.txt, chrom1.txt, Disease_information.txt, IMPC_parameter_description.txt and IMPC_procedure.txt) are cleaned in a similar way. In bespokeTask.txt an extra empty column is removed, the columns are renamed and the rows containing several phenotype IDs separated by commas are split into one row per phenotype ID. In Disease_information.txt the columns are renamed, the comment lines starting with `#` are ignored and the rows containing several mouse genotype IDs separated by `|` are split into one row per genotype ID. The remaining three files are read in with their original headers.

For all five datasets, whitespace is removed from every value, empty values and "NA" are converted to NA and duplicate rows are removed. The cleaned versions are saved as CSV files and are the ones used to populate the staging tables in the database.

### 8. Running the Script

To run the script, the tidyverse package must first be installed. IMPC_SOP_2026.csv and the five supporting text files then need to be placed in the R working directory, and the `files` and `clean_data` paths updated to point to the folder with the raw experimental files and to the chosen location for the cleaned files. DataCleaning.R should be run from top to bottom, as the sections depend on variables created in the earlier ones. Once it has finished, the output files listed in Section 3 should be checked to make sure they have all been created.

### 9. Limitations

The standardisation of strain, life stage and LacZ values only corrects differences in capitalisation and punctuation, so other spelling errors (for example 'Erly Adlt' instead of 'Early Adult') are not corrected and will fail the QC checks. The checks only test format, length and allowed values, and they do not verify whether a value is biologically correct. The cleaning of allele symbols is rule based and covers the KOMP, EUCOMM and NCOM labels only.

Files with the status FLAGGED have incorrect field names but are still included in the cleaned dataset, so they should be filtered out if only fully valid files are needed. When duplicate analysis_ids are found, the most complete record is kept, which may not always be the correct one. Finally, some SOP limits and the lists of accepted values are written directly into the script and they will need to be updated by hand if the SOP changes.

## Database Design and Development

### 1. Overview of the Database

A relational database was created using MySQL and DBeaver to manage, store, and integrate both the data provided by IMPC.

This database manages experimental data, including experimental analysis, phenotype parameters, results of LacZ expression, gene and allele information, disease associations, human phenotype data, transcript and exon data information. 

The database was created to ensure minimization of duplicate data, ensuring of data relationships, preserving original data from experiments and allowing further data management and querying activities.

### 2. Structure of the Database

The database includes 34 tables with 26 foreign key links:

- 24 relational tables integrated with biological and experimental data.
- 9 staging tables containing source data and information about quality control.
- 1 reference table that describes the IMPC specification of data fields.

Primary, foreign and composite keys were used to keep a track of relationships between the biological objects and to maintain referential integrity and reduce data duplication.

The diagram shows the relationships between all the 24 relational tables. Also, it doesn't provide information about staging and reference tables as it makes a diagram more readable.

### 3. Database Files

- Group15_Build.sql: It creates the database schema, tables, keys and relationships, and populates the relational tables using staging data. |
- Group15_DbDump.sql.gz: Compressed backup of the complete database, including all table structures, constraints and stored data.
- Group15_QC.sql: Queries for performing quality checks of data including, data consistency, relational data integrity. 
- Group15_Original_Data_Import.sql: It is a SQL script including binary data of the original experimental files along with corresponding SHA-256 checksums.
- Group15_Query_Genes.sql: Queries to integrate experimental and biological data of five genes 
- Group15_ERD.png: The entity relationship diagram of the relational database.

### 4. Database Development and Data Integration

#### 4.1. Staging Tables

Nine staging tables were created as an initial step to store the source datasets (CSV files) in preparation for transfer into relational databases. 

The staging tables contain:

- IMPC analysis data (cleaned)
- IMPC analysis data (uncleaned)
- QC results
- IMPC parameter description
- IMPC procedure
- Human disease data
- Human phenotype data (Bespoke)
- Chromosome 1 transcript & exon data
- Original experimental CSV files

The cleaned analysis dataset contains 28,685 records, while the uncleaned and quality control analysis each have 28,758 recods.

These datasets were stored separetely to protect the data before and after cleaning and allowing us to compare between original and processed. 

The staging tables also support future data imports without requiring changes to the existing relational structure for datasets with compatible formats.

Original CSV files were stored in binary (LONGBLOB) format with their names and checksums to ensure that data provenance is protected.

#### 4.2. Relational Database Design

The database was implemented using a relational data model with the objective of ensuring minimum repetition and high consistency levels across various datasets originating from the biological domain. 
Not all of the data was stored in a single table, instead tables were developed and structured as entities, representing genes, alleles, strains, experimental analyses, phenotypic parameters, procedures, diseases, phenotypic characteristics and transcripts amongst others. 
Primary keys that included MGI, Ensembl, and Disease Ontology identifiers were selected whenever relevant. 
Auto-increment keys were developed to uniquely and stably represent records in the system (for example: analyses, alleles and human genes).

The main relationships include:

-**Gene – Analysis (One to many)** A mouse gene can correspond to multiple experimental analysis instances. 

-**Gene – Allele (One to many )** A mouse gene can have several alleles. 

-**Parameter – Analysis (One to many)** A phenotype parameter can be collected from several analyses. 

-**Analysis – LacZResult (One to many)** An analysis instance can be composed of several results from LacZ. 

-**Parameter – ParameterGroup (Many to many)** A parameter belongs to a number of groups. 

-**Parameter – ParameterDefinition (Many to many via ParameterDefinitionMap )** This enables the direct and candidate mappings. 

-**HumanGene – Gene – Disease (Linking via GeneDisease)** Human gene, mouse gene and disease associations are maintained here. 

-**HumanGene – Gene (Many to many via HumanPhenotype)** This holds associations from bespoke datasets. 

-**EnsemblGene – Transcript ( One to many)** An Ensembl gene may be expressed in several transcript instances. 

-**Transcript – Exon (Many to many)** TranscriptExon links transcripts to their associated exons and stores exon ranks.

Junction tables were used to handle many to many relationships without duplicating data stored in the entity tables.

Missing annotations were stored as NULL where the relevant data was not available for annotation purposes, and uncertain biological associations were not marked as valid relationships.

#### 4.3. Experimental Data Integration

The cleaned IMPC experimental dataset was integrated into the relational database with gene, allele, strain, parameter, and experimental analysis placed into separate tables.

The Analysis table has 28,685 records. Each record has unique analysis_row_id while the original experiment identifier and filename have also been preserved so the data record can still be traced.

In addition to retaining the initial p-value in the 'p_value_raw' field, a numeric 'p_value' field has been introduced for queries and statistical purposes. Values outside of the range (0-1) are considered missing or invalid and stored as NULL values.

The original classifications for PASS, FAIL and FLAGGED have been retained for filtering experimental data records according to the user's control of quality classification status.

The alleles have been stored in a separate table using MGI identifiers to link them to the corresponding mouse genes.

Expression values for LacZ were transformed from a wide to a long data structure in the database.

In this database, LacZ expression values were stored in the table called LacZResult, with links to other tables Analysis and Tissue. Instead of having a column for every tissue type like tissues, LacZ expression data was stored in this table.

There are 11 tissue categories in this database and 312,449 lacZ expression records are available. In this transformation process, all empty or NA data was removed, whereas all the rest LacZ expression information was retained.

This structure enables queries of gene-specific, parameter-specific and tissue-specific nature, in addition to serving as a platform for further data analysis and the visualization component.

#### 4.4. Parameter & Procedure Integration

Parameter definitions and experimental procedure details were combined from multiple source datasets within the IMPC. Several tables were established to manage the data and define relationships between measurements and their respective metadata.

These tables include the Parameter, ParameterDefinition, PhenotypeProcedure, and ParameterDefinitionMap tables.

The database includes a total of 2,414 distinct parameters, 5,311 parameter definitions, and 51 procedures.

There were mismatches between parameter identifiers in the experimental and metadata datasets. 

Two types of mapping strategies were used to solve this problem:

- EXACT_ID: The parameter identifier in the experimental dataset exactly matches the identifier in the metadata dataset.

- PREFIX_AND_NAME: When no exact identifier match was available, matching identifier suffixes and parameter names were used to identify candidate associations. These mappings have not been independently validated.

The ParameterDefinitionMap table contains 2,002 map records where there are 1,296 exact matches and 706 mapping candidates.

Candidate mappings were generated only for parameters without an exact identifier match.

Parameter definitions without associated experimental parameters were kept in the database to avoid unnecessary information being lost and to support data integration when it is required in the future. These missing parameter or procedure descriptions were never replaced with an annotation to avoid making an incorrect association.

In the mapping table it is also possible for a parameter to have multiple definitions in metadata. 

In the gene-specific queries, GROUP_CONCAT was used to combine multiple associated procedure and metadata values without duplicating experimental analysis records.

#### 4.5. Phenotype Parameter Classification

Six groups of parameters were defined to classify phenotypic measurements carried out in the IMPC in biologically meaningful categories.

In addition to the three compulsory categories (Weight, Images and Brain), Cardiovascular, Hematology, and Metabolism were selected to expand coverage across a wide spectrum of phenotypes.

ParameterGroup and ParameterGroupMember were created to capture the many-to-many relationship between parameters and the categories to which they belong.

The final parameter categories are as follows:

- Weight: 68 parameters corresponding to measurements associated with body weight and weight parameters. 

- Images: 142 parameters corresponding to imaging, X-ray and Dual-energy X-ray Absorptiometry (DXA) measurements.

- Brain: 31 parameters corresponding to brain structures and neural-related phenotypes.

- Cardiovascular: 35 parameters corresponding to cardiac measurements and vascular characteristics. 

- Hematology: 116 parameters corresponding to cell counts and hematology characteristics. 

- Metabolism: 90 parameters corresponding to biochemical and metabolic traits.

Parameters were classified using SQL regular expressions to identify relevant keywords in parameter names. For the Images group, parameter identifiers containing XRY or DXA were also considered.

In total, there were 482 memberships of parameters to groups from the set of 455 unique parameters. Parameters were allowed to be in multiple groups as it was deemed biologically meaningful for them to be a member of multiple groups simultaneously.

The rest of the 1,959 experimental parameters were retained in the data, not given any group and therefore not forced into a potentially incorrect categorization.

Classification is rule based rather than being a properly validated phenotype ontology classification. 

Additional groups and memberships can be introduced in the future without impacting existing experimental data.


#### 4.6. Human Disease Integration

Human disease data was merged into the database to connect human genes, mouse genes and disease information.

Three main tables were created:

- **Disease:** Stores Disease Ontology identifiers and disease names.
- **GeneDisease:** Stores associations between human genes, mouse genes and diseases.
- **DiseaseGenotype:** Stores disease-associated genotype information from the source dataset.

The database contains 5,727 unique diseases, 13,912 gene-disease associations and 7,339 disease-genotype records.

Additional mouse genes that were not present in the IMPC experimental dataset were included to preserve the supplied disease associations.

Composite keys were used where appropriate to prevent duplicate associations. Original genotype identifier strings were retained, while uncertain mouse gene assignments were left as NULL rather than introducing unsupported relationships.

These associations represent relationships reported in the supplied dataset and should not be interpreted as independently validated causal relationships between genes and diseases.


#### 4.7. Bespoke Human Phenotype Integration

Bespoke dataset was integrated as separate human phenotype data source while maintaining relationships of the existing mouse gene and experiment data.

Entrez identifiers were used for human genes and MGI identifiers for mouse genes. Human gene entries were linked to Entrez identifiers using gene symbol matches. These mappings are provisional and require further validation. Additional human and mouse genes were included where necessary.

There were created three main tables for this data source:

- **HumanPhenotype** stores human to mouse gene associations and the IMPC overlap flag.
- **PhenotypeTerm** stores all unique Mammalian Phenotype identifiers (MP) with future names of phenotypes, descriptions.
- **HumanPhenotypeMember** links associations between human and mouse gene pairs to associated phenotype terms.

In the integrated resource, there were collected 28,880 associations between human and mouse genes, 27 unique phenotype terms and 87,315 associations between human and mouse genes to phenotype terms.

Boolean flag impc_overlap was added to indicate whether the gene in the bespoke dataset had a match in the experimental data from IMPC:

- 1 (TRUE): The mouse gene is present in the Analysis table.
- 0 (FALSE): The mouse gene is not present in the Analysis table.

The overlap assessment was conducted with the MGI accession identifiers, instead of gene symbols, to avoid confusion or uncertainty. 

The overlap flag identifies shared mouse genes between the two datasets rather than confirming that the same phenotype was observed in both.

All mouse genes that lacked IMPC experimental data were not filtered out to ensure that we could retain any information that the collaborator provided.

Phenotype names and descriptions were missing from the dataset we received and, hence, those fields were intentionally set to NULL rather than adding information from other sources.

The database architecture allows additional phenotype terms, names, descriptions and gene relationships to be added in the future without having to completely restructure all existing tables.

#### 4.8. Transcript and Exon Integration

Mouse transcript and exon data was integrated into the relational database to support queries on gene structure and transcript organisation.

Four main tables were created:

- **EnsemblGene** stores the Ensembl gene identifier for genes along with their names and chromosome information.
- **Transcript** contains transcript identifiers and maps the transcript to the corresponding gene from EnsemblGene.
- **Exon** stores a list of unique exon identifiers and the start and end coordinates of each exon.
- **TranscriptExon** provides a mapping from the transcripts to their associated exons and stores the rank of the exon relative to other exons within each transcript.

In total, the integrated dataset provides information about 4,990 Ensembl genes, 18,081 transcripts, 49,698 exons, and 84,491 transcript-exon associations.

It should be noted that the IMPC experimental dataset contains entries with the MGI identification system and the chromosome dataset has identifiers from the Ensembl system.For this we created an additional table called **GeneIdentifierMap** that connects the two different identifier systems.

The **GeneIdentifierMap** entries were created based on exact case-sensitive matches of gene symbols. Mouse genes that could match more than one Ensembl gene were not mapped because it would create ambiguity.

A total of 1,155 gene identifer mappings have been generated from this work. The identifiers generated from this project have not been independently validated by another resource.

The supplied chromosome dataset covers chromosome 1 only. Therefore, transcript and exon information is limited to genes represented in this dataset.

Missing transcript or exon information does not indicate the biological absence of transcripts or exons. The database structure allows additional chromosome datasets to be integrated in the future.

#### 4.9. IMPC Data Field Specifications

The DataFieldSpecification table was built to capture the data field specifications detailed in the IMPC SOP documentation.

It captures details on 10 data field specifications such as field names, data types, minimum and maximum values, examples and remarks.

The table information was kept apart from the experiment data so that they can be referred back when interpreting, validating and integrating data in the future.

As the table acts as a reference document and not an entity in terms of data models, it did not appear in the entity relationship diagram.

### 5. Database Restore

The complete database backup is provided as Group15_DbDump.sql.gz. The file was compressed due to the GitHub file size limit. Before restoration, decompress the file using an archive extraction tool or the following terminal command:

`gzip -dk Group15_DbDump.sql.gz`

This produces Group15_DbDump.sql, which contains all table structures, primary and foreign keys, and stored data.

#### 5.1. Local Restore using DBeaver

- Use DBeaver to connect to the local MySQL database server.
- Create a new empty database by providing its name "group15".
- Right-click the created database and click Restore Database found under the Tools Menu.
- Choose the file called Group15_DbDump.sql as the input location for the restore.
- Once all selections have been made, initiate the restore process.
- After the process, check the navigator for the database to ensure that all 34 tables have restored.

It would be better to use an empty database to ensure no data is overwritten or existing tables or records are disrupted.

After restoring the complete database dump, there is no need to run Group15_Build.sql or Group15_Original_Data_Import.sql, as all required table structures and data are already included.

#### 5.2. Database Reconstruction from Source Files

Alternatively, the database can be reconstructed using Group15_Build.sql and the prepared source datasets.

The eight tabular staging datasets must be imported into their corresponding staging tables before continuing with the data population statements in the Build script.

Group15_Original_Data_Import.sql must also be executed after the staging_original_analysis table has been created.

Restoring the complete database dump is the recommended method for accessing the final database.

#### 5.3 Compatibility of Database Names

The local database was constructed using the name group15, while the database designated for Group 15 at HPC is known as database15.

Since the database dump file does not specify a fixed database name, it can be used to recreate the named database on the HPC server.

The script Group15_Query_Genes.sql is not dependent on the name of the database, provided that the correct database is selected prior to running the queries.

The Build, QC, and original data scripts use the local group15 database, with possible changes required to the schema name if these scripts were to be executed against a database with a different name.

### 6. Quality Control and Validation

A separate quality control script, Group15_QC.sql, was created that comprised of 70 numbered checks to verify database completeness, consistency, data coverage and relational integrity.

The quality control checks consist of the following items:

- Checking if tables were correct and foreign key constraints were followed.
- Counting records from the source and database.
- Finding duplicate records as well as missing identifier values.
- Verifying gene/allele/parameter associations.
- Checking for missing or incorrect p-values.
- Verifying the mapping of parameters to procedures.
- Assesment of phenotye parameter group coverage.
- Validation of human gene, disease, and phenotype associations.
- Verification of gene level IMPC overlap flags.
- Checking transcript and exon rank consistency.
- Verifying the integrity of experimental files using SHA-256.

The results obtained from quality control checks were looked into rather than automatically considered errors.

#### 6.1 Database Restore Verification

The latest database backup was used to populate a separate local MySQL database named group15_restore_final and validate whether the backup would produce a functional copy of the original database.

The original and restored databases were cross verified by matching table counts, number of foreign key relationships, number of rows and table checksums across all tables.

The original and restored databases each had 34 tables with 26 relationships. The number of rows and the table checksum for every individual table in both the original and restored database matched exactly.

There were five selected mouse genes where gene-specific analysis was done between the two databases and for all five these results were a match between the original and the restored database.

The matching record counts and table checksums confirmed that the restored database reproduced the stored data of the original database.

The entire quality control script was developed to be executed on a local system. On 1 December 2026, the final database dump was successfully restored to database15 on the KCL HPC server. 

Basic validation checks were performed to avoid unnecessary computational demands on the shared server. The results confirmed 34 tables, 26 foreign keys and 28,685 experimental records. Record counts for the raw and cleaned datasets, human phenotype associations, transcripts, exons, parameters and LacZ expression data matched the local database. 

The query for the five selected mouse genes also returned the expected 532 experimental records.

### 7. Queries About Specific Genes

Group15_Query_Genes.sql was developed to get combined information about the biological background and experiments associated with five particular genes: Adora1, Bend7, Col8a1, Itih4, and Rln1.

The queries in the script have seven main parts:

- Gene-related data and unique identifiers for this species.
- Number of records for different experimental approaches that were performed.
- Number of records describing the LacZ expression.
- Associations with human diseases.
- Human phenotype associations and gene-level IMPC overlap.
- Data about transcripts and exons.
- Integrated experimental results, parameter groups, procedures and mapping methods.

All five genes are associated with 532 records of experiments:

- Adora1 - 4 records
- Bend7 - 87 records
- Col8a1 - 73 records
- Itih4 - 80 records
- Rln1 - 288 records

One-to-many and many-to-many relationships were considered when designing the queries to avoid duplicating experimental records in the results.

The SQL GROUP_CONCAT function was used to combine multiple associated values into comma-separated results while preserving the relationships between identifiers and their associated information.

The developed experimental query script returns one row per analysis_row_id so individual data points such as experiments, p-values, QC classifications that are independent and stay separate from each other in the results.

Appropriate LEFT JOIN operations are applied in the query so the genes and experiments remain in the results in spite of the lack of certain disease, phenotype, or other transcript information.

The absence of any associations in the results implies the lack of information in the integrations data sets instead of the biological absence of such associations.

The query script does not have any hard-coded database name and the user is just supposed to select the correct database name (either the local or HPC one).

### 8. Data Limitations and Future Extensions

The experimental and biological data used in this project have been imported into the database. However, this data is limited by the amount and quality of source information.

- The following items were missing including: some gene names, certain parameter and procedure descriptions, and all phenotype names and descriptions within the bespoke dataset.

- Candidate parameter mappings require additional validation before they can be considered verified associations.

- All mappings involving symbol-based gene identifiers had not yet been validated separately.

- Allele symbols with spelling and formatting variants were stored separately to ensure the accuracy of their associated biological relationships.

- Original genotypes linked to human diseases were retained in their original form, and those where the associated mouse gene was uncertain were stored as NULL.

- While all human phenotype identifiers have been retained, there were no associated names or descriptions for the respective phenotypes.

- The IMPC overlap flag identifies shared genes and not equivalent phenotypes.

- Information related to transcripts and exons were available only for chromosome 1.

- Classification of parameters was not based on any standardized or validated phenotypic ontology.

- All unclassified parameters have been stored in the database.

There is a possibility for further enhancement of this database with additional chromosomal information, phenotypes (names and descriptions), validated identifier mappings, new parameter groupings, and new experimental data.


# 1. Project Overview

The IMPC Phenotype Explorer is an interactive R Shiny dashboard designed to explore and visualise phenotypic data from the International Mouse Phenotyping Consortium (IMPC).

The application allows users to investigate phenotype statistical significance, compare knockout mouse genotypes, and identify clusters of genes with similar phenotype statistical profiles.

# 2. Project Objectives

- Visualise statistical scores across different phenotypes for a selected knockout gene.
- Compare statistical scores across knockout mice for a selected phenotype.
- Identify clusters of genes with similar phenotype p-value patterns.
- Provide an interactive and user-friendly interface for biological data exploration.

# 3. Data Source

The application uses cleaned IMPC phenotype data stored in a CSV file.

The main variables include:
  
  | Variable | Description |
  | gene_symbol | Gene symbol |
  | gene_accession_id | Unique gene accession identifier |
  | allele_symbol | Allele information |
  | strain_name | Mouse strain |
  | parameter_stable_id | Phenotype parameter identifier |
  | parameter_name | Phenotype parameter name |
  | p_value | Statistical p-value |
  | mouse_life_stage | Mouse developmental stage |
  
# 4. Dashboard Features
  
# Visualisation 1 – Gene (Manhattan Plot)
  
This visualisation displays phenotype statistical scores for a selected knockout gene.

- X-axis: Phenotype procedures.
- Y-axis: −log10(p-value).
- Blue points represent statistically significant results.
- Grey points represent non-significant results.
- A dashed line indicates the selected significance threshold.

Users can filter results by gene, allele, strain, life stage, procedure and significance threshold.

# Visualisation 2 – Phenotype (Lollipop Plot)

This visualisation compares knockout mice for a selected phenotype.

- X-axis: −log10(p-value).
- Y-axis: Knockout mouse genotypes.
- Blue points represent statistically significant results.
- Grey points represent non-significant results.

Users can select a phenotype, adjust the significance threshold and control the number of genes displayed.

Genes are ranked according to their minimum p-values for the selected phenotype.

# Visualisation 3 – Gene Clustering (Heatmap)

This visualisation identifies groups of genes with similar phenotype p-value patterns.

- X-axis: Gene symbols.
- Y-axis: Phenotype parameters.
- Blue cells represent low p-values.
- Red cells represent high p-values.
- White cells represent missing values.

Hierarchical clustering is performed using pairwise RMS distance and average linkage. Genes are divided into a maximum of four clusters.

  | Cluster | Colour |
  | Cluster 1　：　Green 
  | Cluster 2 ：Purple 
  | Cluster 3 ： Orange 
  | Cluster 4 ： Blue 
  | Unassigned ： Grey 
  
Cluster labels represent groups of genes with similar statistical profiles rather than predefined biological categories.

Users can select multiple genes to explore their similarities and differences.

# 5. Clustering Methodology

The clustering process includes the following steps:
  
1. Construct a gene-by-phenotype p-value matrix.
2. Calculate median p-values for repeated gene–phenotype observations.
3. Calculate pairwise RMS distances using shared valid phenotype observations.
4. Apply hierarchical clustering with average linkage.
5. Divide the gene dendrogram into a maximum of four clusters.
6. Display the results using a clustered heatmap.

A minimum of two shared valid phenotype observations is required to calculate a pairwise distance. Missing p-values are not imputed.

# 6. Software and R Packages

The application was developed using R and Shiny.

Required R packages:
  
- shiny
- plotly
- dplyr
- DT
- stringr
- htmlwidgets
- pheatmap

# 7. Installation and Usage

# Step 1: Download the repository

Download or clone this repository from GitHub.

# Step 2: Install the required packages

Run the following command in RStudio:
install.packages and library these following packages:
  "shiny",
  "plotly",
  "dplyr",
  "DT",
  "stringr",
  "htmlwidgets",
  "pheatmap"


# Step 3: Prepare the data

Ensure that `app.R` and `clean_dataDF.csv` are stored in the same directory.


# Step 4: Run the application

Open `app.R` in RStudio and click **Run App**.


# Step 5: Explore the dashboard

Use the navigation bar to switch between the three visualisations:
  
- Gene
- Phenotype
- Clusters

# 8. Repository Structure

```text
IMPC-Phenotype-Explorer/
  ├── app.R
├── clean_dataDF.csv
└── README.md
```

# 9. Limitations

- Missing phenotype observations may affect clustering results.
- The number of clusters is predefined for exploratory analysis.
- Similar p-value patterns do not necessarily indicate similar biological functions or effect sizes.
- Large gene selections may increase computational time.
- Zero p-values are excluded from the −log10(p-value) visualisations.

# 10. Future Improvements

- Integrate the dashboard directly with a MySQL database.
- Introduce additional biological phenotype groupings.
- Evaluate the optimal number of clusters using silhouette analysis.
- Improve computational efficiency for large datasets.
- Incorporate additional biological information for cluster interpretation.

# 11. References

  - R Shiny: https://shiny.posit.co/
  - Plotly for R: https://plotly.com/r/
