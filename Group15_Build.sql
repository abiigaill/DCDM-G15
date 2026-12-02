-- Group 15 | Database build (local MySQL)
-- Use an empty local environment; for HPC restore Group15_DbDump.sql instead.
-- Import the eight staging datasets before the first population statement.

-- Create local database

CREATE DATABASE group15
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE group15;

-- IMPC analysis staging tables

CREATE TABLE staging_clean_analysis (
    staging_row_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    file VARCHAR(255),
    gene_accession_id VARCHAR(255),
    gene_symbol VARCHAR(255),
    allele_symbol VARCHAR(512),
    strain_name VARCHAR(255),
    parameter_stable_id VARCHAR(255),
    p_value VARCHAR(100),
    parameter_name TEXT,
    mouse_life_stage VARCHAR(255),
    lacz_blood VARCHAR(100),
    lacz_brain VARCHAR(100),
    lacz_colon VARCHAR(100),
    lacz_eye VARCHAR(100),
    lacz_heart VARCHAR(100),
    lacz_kidney VARCHAR(100),
    lacz_liver VARCHAR(100),
    lacz_lung VARCHAR(100),
    lacz_skeletal_muscle VARCHAR(100),
    lacz_skin VARCHAR(100),
    lacz_vascular_system VARCHAR(100),
    analysis_id VARCHAR(255),
    status VARCHAR(30)
);

CREATE TABLE staging_dirty_analysis (
    staging_row_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    file VARCHAR(255),
    gene_accession_id VARCHAR(255),
    gene_symbol VARCHAR(255),
    allele_symbol VARCHAR(512),
    strain_name VARCHAR(255),
    parameter_stable_id VARCHAR(255),
    p_value VARCHAR(100),
    parameter_name TEXT,
    mouse_life_stage VARCHAR(255),
    lacz_blood VARCHAR(100),
    lacz_brain VARCHAR(100),
    lacz_colon VARCHAR(100),
    lacz_eye VARCHAR(100),
    lacz_heart VARCHAR(100),
    lacz_kidney VARCHAR(100),
    lacz_liver VARCHAR(100),
    lacz_lung VARCHAR(100),
    lacz_skeletal_muscle VARCHAR(100),
    lacz_skin VARCHAR(100),
    lacz_vascular_system VARCHAR(100),
    analysis_id VARCHAR(255),
    flagged VARCHAR(10)
);

-- QC results staging

CREATE TABLE staging_qc_results (
    file VARCHAR(255) PRIMARY KEY,
    status VARCHAR(20)
);

-- Parameter metadata staging

CREATE TABLE staging_parameter_description (
    impcParameterOrigId VARCHAR(50) PRIMARY KEY,
    name VARCHAR(255),
    description TEXT,
    parameterId VARCHAR(50)
);

-- Procedure metadata staging

CREATE TABLE staging_procedure (
    impcParameterOrigId VARCHAR(50) PRIMARY KEY,
    name VARCHAR(255),
    description TEXT,
    isMandatory VARCHAR(20)
);

-- Disease information staging

CREATE TABLE staging_disease_information (
    disease_row_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    human_gene_symbol VARCHAR(100),
    human_gene_name TEXT,
    hgnc_id VARCHAR(50),
    disease_term_name TEXT,
    disease_term_id VARCHAR(50),
    mouse_genotype_ids LONGTEXT,
    mouse_gene_symbol VARCHAR(100),
    mouse_gene_mgi_id VARCHAR(50)
);

-- Bespoke human phenotype staging

CREATE TABLE staging_bespoke_phenotype (
    source_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    human_marker_symbol VARCHAR(100),
    human_entrez_gene_id VARCHAR(50),
    mouse_marker_symbol VARCHAR(100),
    mgi_marker_accession_id VARCHAR(50),
    mp_ids_raw LONGTEXT
);

-- Chromosome 1 staging

CREATE TABLE group15.staging_chrom1 (
    staging_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    ensembl_gene_id VARCHAR(32),
    transcript_id VARCHAR(32),
    gene_name VARCHAR(255),
    exon_id VARCHAR(32),
    exon_start BIGINT UNSIGNED,
    exon_end BIGINT UNSIGNED,
    exon_rank INT UNSIGNED
);

-- Mouse genes (MGI identifiers)

CREATE TABLE group15.Gene (
    gene_accession_id VARCHAR(255) NOT NULL,
    gene_symbol VARCHAR(255),
    PRIMARY KEY (gene_accession_id)
);

-- Phenotype parameters

CREATE TABLE group15.Parameter (
    parameter_stable_id VARCHAR(255) NOT NULL,
    parameter_name TEXT,
    PRIMARY KEY (parameter_stable_id)
);

-- Mouse strains

CREATE TABLE group15.Strain (
    strain_name VARCHAR(255) NOT NULL,
    PRIMARY KEY (strain_name)
);

-- Mouse alleles

CREATE TABLE group15.Allele (
    allele_id BIGINT NOT NULL AUTO_INCREMENT,
    gene_accession_id VARCHAR(255) NOT NULL,
    allele_symbol VARCHAR(100) NOT NULL,

    PRIMARY KEY (allele_id),

    UNIQUE KEY uq_gene_allele (gene_accession_id, allele_symbol),

    CONSTRAINT fk_allele_gene
        FOREIGN KEY (gene_accession_id)
        REFERENCES group15.Gene(gene_accession_id)
);

-- Experimental analyses and QC status

CREATE TABLE group15.Analysis (
    analysis_row_id BIGINT NOT NULL AUTO_INCREMENT,
    file VARCHAR(255) NOT NULL,
    analysis_id VARCHAR(255),
    gene_accession_id VARCHAR(255) NOT NULL,
    allele_id BIGINT,
    strain_name VARCHAR(255),
    parameter_stable_id VARCHAR(255),
    mouse_life_stage VARCHAR(255),
    p_value_raw VARCHAR(100),
    p_value DOUBLE,
    status VARCHAR(20),

    PRIMARY KEY (analysis_row_id),

    UNIQUE KEY uq_analysis_file (file),

    CONSTRAINT fk_analysis_gene
        FOREIGN KEY (gene_accession_id)
        REFERENCES group15.Gene(gene_accession_id),

    CONSTRAINT fk_analysis_allele
        FOREIGN KEY (allele_id)
        REFERENCES group15.Allele(allele_id),

    CONSTRAINT fk_analysis_strain
        FOREIGN KEY (strain_name)
        REFERENCES group15.Strain(strain_name),

    CONSTRAINT fk_analysis_parameter
        FOREIGN KEY (parameter_stable_id)
        REFERENCES group15.Parameter(parameter_stable_id)
);

-- LacZ tissues

CREATE TABLE group15.Tissue (
    tissue_name VARCHAR(100) NOT NULL,
    PRIMARY KEY (tissue_name)
);

-- Tissue-specific LacZ results

CREATE TABLE group15.LacZResult (
    analysis_row_id BIGINT NOT NULL,
    tissue_name VARCHAR(100) NOT NULL,
    expression_status VARCHAR(100),

    PRIMARY KEY (analysis_row_id, tissue_name),

    CONSTRAINT fk_lacz_analysis
        FOREIGN KEY (analysis_row_id)
        REFERENCES group15.Analysis(analysis_row_id),

    CONSTRAINT fk_lacz_tissue
        FOREIGN KEY (tissue_name)
        REFERENCES group15.Tissue(tissue_name)
);

-- Parameter definitions, including unmatched metadata

CREATE TABLE group15.ParameterDefinition (
    impcParameterOrigId VARCHAR(50) NOT NULL,
    source_parameter_id VARCHAR(50),
    parameter_name VARCHAR(255),
    description TEXT,
    parameter_stable_id VARCHAR(255),
    procedure_id INT,
    is_mandatory VARCHAR(20),

    PRIMARY KEY (impcParameterOrigId),

    CONSTRAINT fk_parameterdefinition_parameter
        FOREIGN KEY (parameter_stable_id)
        REFERENCES group15.Parameter(parameter_stable_id)
);

-- Phenotyping procedures

CREATE TABLE group15.PhenotypeProcedure (
    procedure_id INT NOT NULL AUTO_INCREMENT,
    procedure_name VARCHAR(255) NOT NULL,
    description TEXT,

    PRIMARY KEY (procedure_id),
    UNIQUE KEY uq_procedure_name (procedure_name)
);

-- Link parameter definitions to procedures

ALTER TABLE group15.ParameterDefinition
ADD CONSTRAINT fk_parameterdefinition_procedure
FOREIGN KEY (procedure_id)
REFERENCES group15.PhenotypeProcedure(procedure_id);

-- Parameter groups

CREATE TABLE group15.ParameterGroup (
    group_id INT NOT NULL AUTO_INCREMENT,
    group_name VARCHAR(100) NOT NULL,
    description TEXT,

    PRIMARY KEY (group_id),
    UNIQUE KEY uq_group_name (group_name)
);

-- Parameter group membership

CREATE TABLE group15.ParameterGroupMember (
    group_id INT NOT NULL,
    parameter_stable_id VARCHAR(255) NOT NULL,

    PRIMARY KEY (group_id, parameter_stable_id),

    CONSTRAINT fk_groupmember_group
        FOREIGN KEY (group_id)
        REFERENCES group15.ParameterGroup(group_id),

    CONSTRAINT fk_groupmember_parameter
        FOREIGN KEY (parameter_stable_id)
        REFERENCES group15.Parameter(parameter_stable_id)
);

-- Human genes (HGNC and Entrez IDs)

CREATE TABLE group15.HumanGene (
    human_gene_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    entrez_id VARCHAR(50),
    hgnc_id VARCHAR(50),
    human_gene_symbol VARCHAR(100),
    human_gene_name TEXT,

    PRIMARY KEY (human_gene_id),

    UNIQUE KEY uq_humangene_entrez (entrez_id),
    UNIQUE KEY uq_humangene_hgnc (hgnc_id)
);

-- Disease Ontology terms

CREATE TABLE group15.Disease (
    doid VARCHAR(50) NOT NULL,
    disease_name TEXT,

    PRIMARY KEY (doid)
);

-- Human gene–disease links

CREATE TABLE group15.GeneDisease (
    human_gene_id BIGINT UNSIGNED NOT NULL,
    doid VARCHAR(50) NOT NULL,

    PRIMARY KEY (human_gene_id, doid),

    CONSTRAINT fk_genedisease_humangene
        FOREIGN KEY (human_gene_id)
        REFERENCES group15.HumanGene(human_gene_id),

    CONSTRAINT fk_genedisease_disease
        FOREIGN KEY (doid)
        REFERENCES group15.Disease(doid)
);

-- Disease–genotype links

CREATE TABLE group15.DiseaseGenotype (
    doid VARCHAR(50) NOT NULL,
    genotype_id VARCHAR(255) NOT NULL,
    mouse_gene_symbol VARCHAR(100),
    mouse_gene_mgi_id VARCHAR(50),

    PRIMARY KEY (doid, genotype_id),

    CONSTRAINT fk_diseasegenotype_disease
        FOREIGN KEY (doid)
        REFERENCES group15.Disease(doid)
);

-- Human–mouse phenotype pairs and gene-level IMPC overlap

CREATE TABLE group15.HumanPhenotype (
    human_gene_id BIGINT UNSIGNED NOT NULL,
    gene_accession_id VARCHAR(255) NOT NULL,
    impc_overlap BOOLEAN NOT NULL DEFAULT FALSE,

    PRIMARY KEY (human_gene_id, gene_accession_id),

    CONSTRAINT fk_hp_human
        FOREIGN KEY (human_gene_id)
        REFERENCES group15.HumanGene(human_gene_id),

    CONSTRAINT fk_hp_gene
        FOREIGN KEY (gene_accession_id)
        REFERENCES group15.Gene(gene_accession_id)
);

-- MP terms and future annotations

CREATE TABLE group15.PhenotypeTerm (
    phenotype_id VARCHAR(50) NOT NULL,
    phenotype_name TEXT,
    description TEXT,

    PRIMARY KEY (phenotype_id)
);

-- Human–mouse pair to MP term links

CREATE TABLE group15.HumanPhenotypeMember (
    human_gene_id BIGINT UNSIGNED NOT NULL,
    gene_accession_id VARCHAR(255) NOT NULL,
    phenotype_id VARCHAR(50) NOT NULL,

    PRIMARY KEY (human_gene_id, gene_accession_id, phenotype_id),

    CONSTRAINT fk_hpm_hp
        FOREIGN KEY (human_gene_id, gene_accession_id)
        REFERENCES group15.HumanPhenotype(human_gene_id, gene_accession_id),

    CONSTRAINT fk_hpm_term
        FOREIGN KEY (phenotype_id)
        REFERENCES group15.PhenotypeTerm(phenotype_id)
);

-- Ensembl genes

CREATE TABLE group15.EnsemblGene (
    ensembl_gene_id VARCHAR(32) NOT NULL,
    gene_name VARCHAR(255),
    chromosome VARCHAR(10) NOT NULL,

    PRIMARY KEY (ensembl_gene_id)
);

-- Transcripts

CREATE TABLE group15.Transcript (
    transcript_id VARCHAR(32) NOT NULL,
    ensembl_gene_id VARCHAR(32) NOT NULL,

    PRIMARY KEY (transcript_id),

    CONSTRAINT fk_transcript_gene
        FOREIGN KEY (ensembl_gene_id)
        REFERENCES group15.EnsemblGene(ensembl_gene_id)
);

-- Exon coordinates

CREATE TABLE group15.Exon (
    exon_id VARCHAR(32) NOT NULL,
    exon_start BIGINT UNSIGNED NOT NULL,
    exon_end BIGINT UNSIGNED NOT NULL,

    PRIMARY KEY (exon_id)
);

-- Transcript–exon links and exon rank

CREATE TABLE group15.TranscriptExon (
    transcript_id VARCHAR(32) NOT NULL,
    exon_id VARCHAR(32) NOT NULL,
    exon_rank INT UNSIGNED NOT NULL,

    PRIMARY KEY (transcript_id, exon_id),

    CONSTRAINT fk_transcriptexon_transcript
        FOREIGN KEY (transcript_id)
        REFERENCES group15.Transcript(transcript_id),

    CONSTRAINT fk_transcriptexon_exon
        FOREIGN KEY (exon_id)
        REFERENCES group15.Exon(exon_id)
);

-- Provisional MGI–Ensembl mapping table

CREATE TABLE group15.GeneIdentifierMap (
    gene_accession_id VARCHAR(255) NOT NULL,
    ensembl_gene_id VARCHAR(32) NOT NULL,

    PRIMARY KEY (gene_accession_id, ensembl_gene_id),

    CONSTRAINT fk_genemap_gene
        FOREIGN KEY (gene_accession_id)
        REFERENCES group15.Gene(gene_accession_id),

    CONSTRAINT fk_genemap_ensembl
        FOREIGN KEY (ensembl_gene_id)
        REFERENCES group15.EnsemblGene(ensembl_gene_id)
);

-- Insert 11 LacZ tissues
-- Pause here to import all eight staging datasets before continuing.

INSERT INTO group15.Tissue (tissue_name)
VALUES
    ('blood'),
    ('brain'),
    ('colon'),
    ('eye'),
    ('heart'),
    ('kidney'),
    ('liver'),
    ('lung'),
    ('skeletal_muscle'),
    ('skin'),
    ('vascular_system');

-- Insert six parameter groups

INSERT INTO group15.ParameterGroup (group_name, description)
VALUES
    ('Weight', 'Body weight and related measurements'),
    ('Images', 'Imaging-based phenotype measurements'),
    ('Brain', 'Brain and neurological phenotype measurements'),
    ('Cardiovascular', 'Heart and cardiovascular measurements'),
    ('Hematology', 'Blood and hematological measurements'),
    ('Metabolism', 'Metabolic and biochemical measurements');

-- Extend disease links to include mouse gene IDs

ALTER TABLE group15.GeneDisease
    ADD COLUMN gene_accession_id VARCHAR(255) NOT NULL
        AFTER human_gene_id,

    DROP PRIMARY KEY,

    ADD PRIMARY KEY (
        human_gene_id,
        gene_accession_id,
        doid
    ),

    ADD CONSTRAINT fk_genedisease_mousegene
        FOREIGN KEY (gene_accession_id)
        REFERENCES group15.Gene(gene_accession_id);

-- Load mouse genes from cleaned IMPC data; exclude missing IDs
    

INSERT INTO group15.Gene (
    gene_accession_id,
    gene_symbol
)
SELECT
    TRIM(gene_accession_id),
    MAX(
        CASE
            WHEN gene_symbol IS NULL
              OR TRIM(gene_symbol) = ''
              OR UPPER(TRIM(gene_symbol)) = 'NA'
            THEN NULL
            ELSE TRIM(gene_symbol)
        END
    )
FROM group15.staging_clean_analysis
WHERE gene_accession_id IS NOT NULL
  AND TRIM(gene_accession_id) <> ''
  AND UPPER(TRIM(gene_accession_id)) <> 'NA'
GROUP BY TRIM(gene_accession_id);

-- Load unique parameters

INSERT INTO group15.Parameter (
    parameter_stable_id,
    parameter_name
)
SELECT
    TRIM(parameter_stable_id),
    MAX(
        CASE
            WHEN parameter_name IS NULL
              OR TRIM(parameter_name) = ''
              OR UPPER(TRIM(parameter_name)) = 'NA'
            THEN NULL
            ELSE TRIM(parameter_name)
        END
    )
FROM group15.staging_clean_analysis
WHERE parameter_stable_id IS NOT NULL
  AND TRIM(parameter_stable_id) <> ''
  AND UPPER(TRIM(parameter_stable_id)) <> 'NA'
GROUP BY TRIM(parameter_stable_id);

-- Load unique strains

INSERT INTO group15.Strain (strain_name)
SELECT DISTINCT
    TRIM(strain_name)
FROM group15.staging_clean_analysis
WHERE strain_name IS NOT NULL
  AND TRIM(strain_name) <> ''
  AND UPPER(TRIM(strain_name)) <> 'NA';

-- Load unique gene–allele pairs

INSERT INTO group15.Allele (
    gene_accession_id,
    allele_symbol
)
SELECT
    TRIM(gene_accession_id),
    TRIM(allele_symbol)
FROM group15.staging_clean_analysis
WHERE gene_accession_id IS NOT NULL
  AND TRIM(gene_accession_id) <> ''
  AND UPPER(TRIM(gene_accession_id)) <> 'NA'
  AND allele_symbol IS NOT NULL
  AND TRIM(allele_symbol) <> ''
  AND UPPER(TRIM(allele_symbol)) <> 'NA'
GROUP BY
    TRIM(gene_accession_id),
    TRIM(allele_symbol);

-- Load analyses; retain raw p-values and accept numeric values in [0, 1]

INSERT INTO group15.Analysis (
    file,
    analysis_id,
    gene_accession_id,
    allele_id,
    strain_name,
    parameter_stable_id,
    mouse_life_stage,
    p_value_raw,
    p_value,
    status
)
SELECT
    TRIM(s.file),

    NULLIF(TRIM(s.analysis_id), ''),

    TRIM(s.gene_accession_id),

    a.allele_id,

    NULLIF(TRIM(s.strain_name), ''),

    NULLIF(TRIM(s.parameter_stable_id), ''),

    NULLIF(TRIM(s.mouse_life_stage), ''),

    s.p_value,

    CASE
        WHEN TRIM(s.p_value) REGEXP
            '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$'
        THEN
            CASE
                WHEN CAST(TRIM(s.p_value) AS DOUBLE)
                     BETWEEN 0 AND 1
                THEN CAST(TRIM(s.p_value) AS DOUBLE)
                ELSE NULL
            END
        ELSE NULL
    END,

    s.status

FROM group15.staging_clean_analysis AS s

LEFT JOIN group15.Allele AS a
    ON TRIM(s.gene_accession_id) = a.gene_accession_id
   AND TRIM(s.allele_symbol) = a.allele_symbol;

-- Reshape LacZ measurements from wide to long format

INSERT INTO group15.LacZResult (
    analysis_row_id,
    tissue_name,
    expression_status
)
SELECT
    x.analysis_row_id,
    x.tissue_name,
    x.expression_status
FROM (
    SELECT
        a.analysis_row_id,
        t.tissue_name,

        TRIM(
            CASE t.tissue_name
                WHEN 'blood' THEN s.lacz_blood
                WHEN 'brain' THEN s.lacz_brain
                WHEN 'colon' THEN s.lacz_colon
                WHEN 'eye' THEN s.lacz_eye
                WHEN 'heart' THEN s.lacz_heart
                WHEN 'kidney' THEN s.lacz_kidney
                WHEN 'liver' THEN s.lacz_liver
                WHEN 'lung' THEN s.lacz_lung
                WHEN 'skeletal_muscle' THEN s.lacz_skeletal_muscle
                WHEN 'skin' THEN s.lacz_skin
                WHEN 'vascular_system' THEN s.lacz_vascular_system
            END
        ) AS expression_status

    FROM group15.Analysis AS a

    JOIN group15.staging_clean_analysis AS s
        ON a.file = TRIM(s.file)

    CROSS JOIN group15.Tissue AS t
) AS x

WHERE x.expression_status IS NOT NULL
  AND x.expression_status <> ''
  AND UPPER(x.expression_status) <> 'NA';

-- Load procedures and available descriptions

INSERT INTO group15.PhenotypeProcedure (
    procedure_name,
    description
)
SELECT
    TRIM(name),
    MAX(NULLIF(TRIM(description), ''))
FROM group15.staging_procedure
WHERE name IS NOT NULL
  AND TRIM(name) <> ''
  AND UPPER(TRIM(name)) <> 'NA'
GROUP BY TRIM(name);

-- Load parameter definitions and available procedure links

INSERT INTO group15.ParameterDefinition (
    impcParameterOrigId,
    source_parameter_id,
    parameter_name,
    description,
    parameter_stable_id,
    procedure_id,
    is_mandatory
)
SELECT
    s.impcParameterOrigId,
    NULLIF(TRIM(s.parameterId), ''),
    NULLIF(TRIM(s.name), ''),
    s.description,
    p.parameter_stable_id,
    pp.procedure_id,
    sp.isMandatory

FROM group15.staging_parameter_description AS s

LEFT JOIN group15.staging_procedure AS sp
    ON s.impcParameterOrigId = sp.impcParameterOrigId

LEFT JOIN group15.PhenotypeProcedure AS pp
    ON TRIM(sp.name) = pp.procedure_name

LEFT JOIN group15.Parameter AS p
    ON TRIM(s.parameterId) = p.parameter_stable_id;

-- Parameter definition mapping table

CREATE TABLE group15.ParameterDefinitionMap (
    parameter_stable_id VARCHAR(255) NOT NULL,
    impcParameterOrigId VARCHAR(50) NOT NULL,
    mapping_method VARCHAR(40) NOT NULL,

    PRIMARY KEY (parameter_stable_id, impcParameterOrigId),

    CONSTRAINT fk_pdm_parameter
        FOREIGN KEY (parameter_stable_id)
        REFERENCES group15.Parameter(parameter_stable_id),

    CONSTRAINT fk_pdm_definition
        FOREIGN KEY (impcParameterOrigId)
        REFERENCES group15.ParameterDefinition(impcParameterOrigId)
);

-- EXACT_ID: direct parameter ID matches

INSERT INTO group15.ParameterDefinitionMap (
    parameter_stable_id,
    impcParameterOrigId,
    mapping_method
)
SELECT
    pd.parameter_stable_id,
    pd.impcParameterOrigId,
    'EXACT_ID'
FROM group15.ParameterDefinition AS pd
WHERE pd.parameter_stable_id IS NOT NULL;

-- PREFIX_AND_NAME: unvalidated candidates based on ID suffix and name

INSERT INTO group15.ParameterDefinitionMap (
    parameter_stable_id,
    impcParameterOrigId,
    mapping_method
)
SELECT DISTINCT
    p.parameter_stable_id,
    pd.impcParameterOrigId,
    'PREFIX_AND_NAME'

FROM group15.Parameter AS p

JOIN group15.ParameterDefinition AS pd
    ON pd.source_parameter_id = CONCAT(
        'IMPC_',
        SUBSTRING(
            p.parameter_stable_id,
            LOCATE('_', p.parameter_stable_id) + 1
        )
    )
    AND LOWER(TRIM(pd.parameter_name)) =
        LOWER(TRIM(p.parameter_name))

WHERE NOT EXISTS (
    SELECT 1
    FROM group15.ParameterDefinition AS d
    WHERE d.parameter_stable_id = p.parameter_stable_id
);

-- Group weight-related parameters by name

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Weight'
WHERE p.parameter_name IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      '(^|[^[:alnum:]])weight([^[:alnum:]]|$)';

-- Group imaging parameters by name

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Images'
WHERE p.parameter_name IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      '(^|[^[:alnum:]])(image|images|imaging)([^[:alnum:]]|$)';

-- Add XRY and DXA parameters to Images

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Images'
WHERE p.parameter_stable_id REGEXP '(^|_)(XRY|DXA)_'
  AND NOT EXISTS (
      SELECT 1
      FROM group15.ParameterGroupMember AS pgm
      WHERE pgm.group_id = pg.group_id
        AND pgm.parameter_stable_id = p.parameter_stable_id
  );

-- Group brain-related parameters by name

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Brain'
WHERE p.parameter_name IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      'brain|cerebell|cerebr|hippocamp|neurolog'
  AND NOT EXISTS (
      SELECT 1
      FROM group15.ParameterGroupMember AS pgm
      WHERE pgm.group_id = pg.group_id
        AND pgm.parameter_stable_id = p.parameter_stable_id
  );

-- Group cardiovascular parameters by name

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Cardiovascular'
WHERE p.parameter_name IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      'heart|cardiac|cardiovascular|blood pressure|aort|arterial|artery|electrocardio|echocardio|pulse rate'
  AND NOT EXISTS (
      SELECT 1
      FROM group15.ParameterGroupMember AS pgm
      WHERE pgm.group_id = pg.group_id
        AND pgm.parameter_stable_id = p.parameter_stable_id
  );

-- Group haematology parameters by name

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Hematology'
WHERE p.parameter_name IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      'haemoglobin|hemoglobin|hematocrit|haematocrit|erythrocyte|leukocyte|leucocyte|platelet|red blood cell|white blood cell|neutrophil|lymphocyte|monocyte|eosinophil|basophil|reticulocyte'
  AND NOT EXISTS (
      SELECT 1
      FROM group15.ParameterGroupMember AS pgm
      WHERE pgm.group_id = pg.group_id
        AND pgm.parameter_stable_id = p.parameter_stable_id
  );

-- Group metabolic parameters by name

INSERT INTO group15.ParameterGroupMember (
    group_id,
    parameter_stable_id
)
SELECT
    pg.group_id,
    p.parameter_stable_id
FROM group15.Parameter AS p
JOIN group15.ParameterGroup AS pg
    ON pg.group_name = 'Metabolism'
WHERE p.parameter_name IS NOT NULL
  AND LOWER(p.parameter_name) REGEXP
      'glucose|insulin|cholesterol|triglyceride|lipid|metaboli|glycogen|lactate|ketone|creatinine|urea|bilirubin|albumin'
  AND NOT EXISTS (
      SELECT 1
      FROM group15.ParameterGroupMember AS pgm
      WHERE pgm.group_id = pg.group_id
        AND pgm.parameter_stable_id = p.parameter_stable_id
  );

-- Load human genes using HGNC IDs

INSERT INTO group15.HumanGene (
    hgnc_id,
    human_gene_symbol,
    human_gene_name
)
SELECT
    TRIM(hgnc_id),
    MAX(NULLIF(TRIM(human_gene_symbol), '')),
    MAX(NULLIF(TRIM(human_gene_name), ''))
FROM group15.staging_disease_information
WHERE hgnc_id IS NOT NULL
  AND TRIM(hgnc_id) <> ''
  AND UPPER(TRIM(hgnc_id)) <> 'NA'
GROUP BY TRIM(hgnc_id);

-- Load disease terms using DOIDs

INSERT INTO group15.Disease (
    doid,
    disease_name
)
SELECT
    TRIM(disease_term_id),
    MAX(NULLIF(TRIM(disease_term_name), ''))
FROM group15.staging_disease_information
WHERE disease_term_id IS NOT NULL
  AND TRIM(disease_term_id) <> ''
  AND UPPER(TRIM(disease_term_id)) <> 'NA'
GROUP BY TRIM(disease_term_id);

-- Add disease-associated mouse genes; retain only unambiguous symbols

INSERT INTO group15.Gene (
    gene_accession_id,
    gene_symbol
)
SELECT
    TRIM(s.mouse_gene_mgi_id),

    CASE
        WHEN COUNT(DISTINCT
            CASE
                WHEN s.mouse_gene_symbol IS NOT NULL
                 AND TRIM(s.mouse_gene_symbol) <> ''
                 AND UPPER(TRIM(s.mouse_gene_symbol)) <> 'NA'
                THEN LOWER(TRIM(s.mouse_gene_symbol))
            END
        ) = 1
        THEN MAX(
            CASE
                WHEN s.mouse_gene_symbol IS NOT NULL
                 AND TRIM(s.mouse_gene_symbol) <> ''
                 AND UPPER(TRIM(s.mouse_gene_symbol)) <> 'NA'
                THEN TRIM(s.mouse_gene_symbol)
            END
        )
        ELSE NULL
    END

FROM group15.staging_disease_information AS s

LEFT JOIN group15.Gene AS g
    ON TRIM(s.mouse_gene_mgi_id) = g.gene_accession_id

WHERE s.mouse_gene_mgi_id IS NOT NULL
  AND TRIM(s.mouse_gene_mgi_id) <> ''
  AND UPPER(TRIM(s.mouse_gene_mgi_id)) <> 'NA'
  AND g.gene_accession_id IS NULL

GROUP BY TRIM(s.mouse_gene_mgi_id);

-- Load human–mouse gene–disease links from source IDs

INSERT INTO group15.GeneDisease (
    human_gene_id,
    gene_accession_id,
    doid
)
SELECT DISTINCT
    h.human_gene_id,
    g.gene_accession_id,
    d.doid

FROM group15.staging_disease_information AS s

JOIN group15.HumanGene AS h
    ON TRIM(s.hgnc_id) = h.hgnc_id

JOIN group15.Gene AS g
    ON TRIM(s.mouse_gene_mgi_id) = g.gene_accession_id

JOIN group15.Disease AS d
    ON TRIM(s.disease_term_id) = d.doid;

-- Load disease–genotype pairs without assigning ambiguous mouse genes

INSERT INTO group15.DiseaseGenotype (
    doid,
    genotype_id
)
SELECT DISTINCT
    d.doid,
    TRIM(s.mouse_genotype_ids)
FROM group15.staging_disease_information AS s
JOIN group15.Disease AS d
    ON d.doid = TRIM(s.disease_term_id)
WHERE s.mouse_genotype_ids IS NOT NULL
  AND TRIM(s.mouse_genotype_ids) <> ''
  AND UPPER(TRIM(s.mouse_genotype_ids)) <> 'NA';

-- Add bespoke mouse genes; retain only unambiguous symbols

INSERT INTO group15.Gene (
    gene_accession_id,
    gene_symbol
)
SELECT
    TRIM(s.mgi_marker_accession_id),

    CASE
        WHEN COUNT(DISTINCT
            CASE
                WHEN s.mouse_marker_symbol IS NOT NULL
                 AND TRIM(s.mouse_marker_symbol) <> ''
                 AND UPPER(TRIM(s.mouse_marker_symbol)) <> 'NA'
                THEN LOWER(TRIM(s.mouse_marker_symbol))
            END
        ) = 1
        THEN MAX(
            CASE
                WHEN s.mouse_marker_symbol IS NOT NULL
                 AND TRIM(s.mouse_marker_symbol) <> ''
                 AND UPPER(TRIM(s.mouse_marker_symbol)) <> 'NA'
                THEN TRIM(s.mouse_marker_symbol)
            END
        )
        ELSE NULL
    END

FROM group15.staging_bespoke_phenotype AS s

LEFT JOIN group15.Gene AS g
    ON TRIM(s.mgi_marker_accession_id) = g.gene_accession_id

WHERE s.mgi_marker_accession_id IS NOT NULL
  AND TRIM(s.mgi_marker_accession_id) <> ''
  AND UPPER(TRIM(s.mgi_marker_accession_id)) <> 'NA'
  AND g.gene_accession_id IS NULL

GROUP BY TRIM(s.mgi_marker_accession_id);

-- Link Entrez IDs by one-to-one symbol matches; provisional mapping

UPDATE group15.HumanGene AS h

JOIN (
    SELECT DISTINCT
        TRIM(human_entrez_gene_id) AS entrez_id,
        LOWER(TRIM(human_marker_symbol)) AS symbol_key
    FROM group15.staging_bespoke_phenotype
    WHERE human_entrez_gene_id IS NOT NULL
      AND TRIM(human_entrez_gene_id) <> ''
      AND UPPER(TRIM(human_entrez_gene_id)) <> 'NA'
      AND human_marker_symbol IS NOT NULL
      AND TRIM(human_marker_symbol) <> ''
) AS b
    ON LOWER(TRIM(h.human_gene_symbol)) = b.symbol_key

SET h.entrez_id = b.entrez_id

WHERE h.entrez_id IS NULL;

-- Add remaining human genes using Entrez IDs

INSERT INTO group15.HumanGene (
    entrez_id,
    human_gene_symbol
)
SELECT
    TRIM(s.human_entrez_gene_id),
    MAX(NULLIF(TRIM(s.human_marker_symbol), ''))

FROM group15.staging_bespoke_phenotype AS s

LEFT JOIN group15.HumanGene AS h
    ON TRIM(s.human_entrez_gene_id) = h.entrez_id

WHERE s.human_entrez_gene_id IS NOT NULL
  AND TRIM(s.human_entrez_gene_id) <> ''
  AND UPPER(TRIM(s.human_entrez_gene_id)) <> 'NA'
  AND h.human_gene_id IS NULL

GROUP BY TRIM(s.human_entrez_gene_id);

-- Load MP IDs for future annotation

INSERT INTO group15.PhenotypeTerm (
    phenotype_id
)
SELECT DISTINCT
    TRIM(mp_ids_raw)
FROM group15.staging_bespoke_phenotype
WHERE mp_ids_raw IS NOT NULL
  AND TRIM(mp_ids_raw) <> ''
  AND UPPER(TRIM(mp_ids_raw)) <> 'NA';

-- Load human–mouse pairs; overlap means the mouse gene occurs in Analysis

INSERT INTO group15.HumanPhenotype (
    human_gene_id,
    gene_accession_id,
    impc_overlap
)

SELECT DISTINCT
    h.human_gene_id,
    g.gene_accession_id,

    EXISTS (
        SELECT 1
        FROM group15.Analysis AS a
        WHERE a.gene_accession_id = g.gene_accession_id
    ) AS impc_overlap

FROM group15.staging_bespoke_phenotype AS s

JOIN group15.HumanGene AS h
    ON TRIM(s.human_entrez_gene_id) = h.entrez_id

JOIN group15.Gene AS g
    ON TRIM(s.mgi_marker_accession_id) = g.gene_accession_id

WHERE s.human_entrez_gene_id IS NOT NULL
  AND TRIM(s.human_entrez_gene_id) <> ''
  AND UPPER(TRIM(s.human_entrez_gene_id)) <> 'NA'

  AND s.mgi_marker_accession_id IS NOT NULL
  AND TRIM(s.mgi_marker_accession_id) <> ''
  AND UPPER(TRIM(s.mgi_marker_accession_id)) <> 'NA'

  AND NOT EXISTS (
      SELECT 1
      FROM group15.HumanPhenotype AS hp
      WHERE hp.human_gene_id = h.human_gene_id
        AND hp.gene_accession_id = g.gene_accession_id
  );
  
  
-- Load distinct human–mouse–MP associations
  

INSERT INTO group15.HumanPhenotypeMember (
    human_gene_id,
    gene_accession_id,
    phenotype_id
)

SELECT DISTINCT
    h.human_gene_id,
    g.gene_accession_id,
    pt.phenotype_id

FROM group15.staging_bespoke_phenotype AS s

JOIN group15.HumanGene AS h
    ON TRIM(s.human_entrez_gene_id) = h.entrez_id

JOIN group15.Gene AS g
    ON TRIM(s.mgi_marker_accession_id) = g.gene_accession_id

JOIN group15.HumanPhenotype AS hp
    ON hp.human_gene_id = h.human_gene_id
   AND hp.gene_accession_id = g.gene_accession_id

JOIN group15.PhenotypeTerm AS pt
    ON TRIM(s.mp_ids_raw) = pt.phenotype_id

WHERE s.mp_ids_raw IS NOT NULL
  AND TRIM(s.mp_ids_raw) <> ''
  AND UPPER(TRIM(s.mp_ids_raw)) <> 'NA'

  AND NOT EXISTS (
      SELECT 1
      FROM group15.HumanPhenotypeMember AS hpm
      WHERE hpm.human_gene_id = h.human_gene_id
        AND hpm.gene_accession_id = g.gene_accession_id
        AND hpm.phenotype_id = pt.phenotype_id
  );

-- Load chromosome 1 genes; missing or conflicting names remain NULL
  

INSERT INTO group15.EnsemblGene (
    ensembl_gene_id,
    gene_name,
    chromosome
)
SELECT
    TRIM(s.ensembl_gene_id),

    CASE
        WHEN COUNT(DISTINCT
            CASE
                WHEN s.gene_name IS NOT NULL
                 AND TRIM(s.gene_name) <> ''
                 AND UPPER(TRIM(s.gene_name)) <> 'NA'
                THEN LOWER(TRIM(s.gene_name))
            END
        ) = 1
        THEN MAX(
            CASE
                WHEN s.gene_name IS NOT NULL
                 AND TRIM(s.gene_name) <> ''
                 AND UPPER(TRIM(s.gene_name)) <> 'NA'
                THEN TRIM(s.gene_name)
            END
        )
        ELSE NULL
    END,

    '1'

FROM group15.staging_chrom1 AS s

LEFT JOIN group15.EnsemblGene AS eg
    ON TRIM(s.ensembl_gene_id) = eg.ensembl_gene_id

WHERE s.ensembl_gene_id IS NOT NULL
  AND TRIM(s.ensembl_gene_id) <> ''
  AND UPPER(TRIM(s.ensembl_gene_id)) <> 'NA'
  AND eg.ensembl_gene_id IS NULL

GROUP BY TRIM(s.ensembl_gene_id);

-- Load chromosome 1 transcripts and parent genes

INSERT INTO group15.Transcript (
    transcript_id,
    ensembl_gene_id
)
SELECT DISTINCT
    TRIM(s.transcript_id),
    TRIM(s.ensembl_gene_id)

FROM group15.staging_chrom1 AS s

JOIN group15.EnsemblGene AS eg
    ON TRIM(s.ensembl_gene_id) = eg.ensembl_gene_id

LEFT JOIN group15.Transcript AS t
    ON TRIM(s.transcript_id) = t.transcript_id

WHERE s.transcript_id IS NOT NULL
  AND TRIM(s.transcript_id) <> ''
  AND UPPER(TRIM(s.transcript_id)) <> 'NA'

  AND s.ensembl_gene_id IS NOT NULL
  AND TRIM(s.ensembl_gene_id) <> ''
  AND UPPER(TRIM(s.ensembl_gene_id)) <> 'NA'

  AND t.transcript_id IS NULL;

  
-- Load exon coordinates from chromosome 1

INSERT INTO group15.Exon (
    exon_id,
    exon_start,
    exon_end
)

SELECT
    TRIM(s.exon_id),
    MIN(CAST(s.exon_start AS UNSIGNED)),
    MAX(CAST(s.exon_end AS UNSIGNED))

FROM group15.staging_chrom1 AS s

LEFT JOIN group15.Exon AS e
    ON TRIM(s.exon_id) = e.exon_id

WHERE s.exon_id IS NOT NULL
  AND TRIM(s.exon_id) <> ''
  AND UPPER(TRIM(s.exon_id)) <> 'NA'
  AND e.exon_id IS NULL

GROUP BY TRIM(s.exon_id);

-- Load transcript–exon pairs and preserve exon rank

INSERT INTO group15.TranscriptExon (
    transcript_id,
    exon_id,
    exon_rank
)

SELECT DISTINCT
    TRIM(s.transcript_id),
    TRIM(s.exon_id),
    CAST(s.exon_rank AS UNSIGNED)

FROM group15.staging_chrom1 AS s

JOIN group15.Transcript AS t
    ON TRIM(s.transcript_id) = t.transcript_id

JOIN group15.Exon AS e
    ON TRIM(s.exon_id) = e.exon_id

WHERE s.transcript_id IS NOT NULL
  AND TRIM(s.transcript_id) <> ''
  AND UPPER(TRIM(s.transcript_id)) <> 'NA'

  AND s.exon_id IS NOT NULL
  AND TRIM(s.exon_id) <> ''
  AND UPPER(TRIM(s.exon_id)) <> 'NA'

  AND NOT EXISTS (
      SELECT 1
      FROM group15.TranscriptExon AS te
      WHERE te.transcript_id = TRIM(s.transcript_id)
        AND te.exon_id = TRIM(s.exon_id)
  );
  
-- Map unique, case-sensitive gene symbols; ambiguous matches are excluded.
-- Symbol matches are provisional and not externally validated.

INSERT INTO group15.GeneIdentifierMap (
    gene_accession_id,
    ensembl_gene_id
)
SELECT
    g.gene_accession_id,
    MIN(eg.ensembl_gene_id)
FROM group15.Gene g
INNER JOIN group15.EnsemblGene eg
    ON CAST(g.gene_symbol AS BINARY) =
       CAST(eg.gene_name AS BINARY)
GROUP BY g.gene_accession_id
HAVING COUNT(DISTINCT eg.ensembl_gene_id) = 1;

-- Preserve original CSV bytes and SHA-256 checksums

CREATE TABLE group15.staging_original_analysis (
    file VARCHAR(255) NOT NULL,
    raw_content LONGBLOB NOT NULL,
    sha256_checksum CHAR(64) NOT NULL,
    PRIMARY KEY (file)
);

-- IMPC SOP field specifications

CREATE TABLE group15.DataFieldSpecification (
    specification_id INT AUTO_INCREMENT PRIMARY KEY,
    data_field VARCHAR(255),
    data_type VARCHAR(100),
    min_value VARCHAR(255),
    max_value VARCHAR(255),
    example_values TEXT,
    remarks TEXT
);

-- Run Group15_Original_Data_Import.sql once the original-data staging table exists.
-- Expected: 28,758 files; no checksum errors.
-- Populate SOP reference values below as supplied.

INSERT INTO group15.DataFieldSpecification
(data_field, data_type, min_value, max_value,
 example_values, remarks)
VALUES
('analysis_id', 'String', '15', '15',
 'an1000438934',
 'Unique 12 character string containing alphanumerical values for each analysis'),

('gene_accession_id', 'String', '9', '11',
 'MGI:2679336',
 'Unique alphanumeric character string that is used to unambiguously identify a particular record in the Mouse Genome Informatics database'),

('gene_symbol', 'String', '1', '13',
 'Scart2',
 'Official mouse gene symbol in title format; alphanumeric'),

('strain_name', 'String', '3', '25',
 'C57BL/6N',
 'Name of mouse strain. Values are B6Brd;B6Dnk;B6N-Tyr<c-Brd>, C57BL/6Brd-Tyr<c-Brd>, C57BL/6Dnk, C57BL/6JTyr;C57BL/6N, C57BL/6N, C57BL/6NCrl, C57BL/6NJ, C57BL/6NTac, C57BL/6NTacDen'),

('mouse_life_stage', 'String', '4', '17',
 'E15.5',
 'Developmental stage of mice being analysed. Values are E12.5; E15.5; E18.5; E9.5; Early adult; Late adult; Middle aged adult'),

('parameter_id', 'String', '15', '20',
 'IMPC_GRS_009_001',
 'ID of phenotyping parameter; alphanumeric'),

('parameter_name', 'String', '2', '200',
 'Forelimb and hindlimb grip strength measurement mean',
 'Name of phenotyping parameter'),

('pvalue', 'Float', '0', '1',
 '0.8004226',
 'Statistical output of the analysis'),

('allele_symbol', 'String', '10', '35',
 'Scart2<tm1b(KOMP)Wtsi>',
 'Must match gene_symbol, can be used to access more info about specific mutation. Follows standard International Committee on Standardized Genetic Nomenclature for Mice; must have properly closed parentheses and angle brackets. '),

('lacz_*', 'String', '7', '19',
 'no expression',
 'Expression data using the lacZ reporter gene to map where mouse genes are expressed in different tissues. Values are: No data, ambiguous, expression, imageOnly, no expression, tissue not available. ');
