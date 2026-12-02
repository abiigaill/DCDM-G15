-- Group 15: Database quality control
-- Run after all 9 staging and 25 non-staging tables are populated.
-- EXACT_ID = direct match; PREFIX_AND_NAME = unvalidated candidate.
-- GeneIdentifierMap contains provisional symbol matches.
-- Nonzero findings may reflect source limitations, not necessarily errors.
-- Compare counts and investigate discrepancies; successful execution alone is not validation.

-- 01. Database structure, tissues and groups
SELECT (SELECT COUNT(*)
     FROM information_schema.TABLES
     WHERE TABLE_SCHEMA = 'group15' AND TABLE_TYPE = 'BASE TABLE') AS total_tables, (SELECT COUNT(*)
     FROM information_schema.TABLE_CONSTRAINTS
     WHERE TABLE_SCHEMA = 'group15' AND CONSTRAINT_TYPE = 'FOREIGN KEY') AS total_foreign_keys,
    (SELECT COUNT(*)
     FROM group15.Tissue) AS total_tissues, (SELECT COUNT(*)
     FROM group15.ParameterGroup) AS total_parameter_groups;

-- 02. Clean analysis import
SELECT COUNT(*) AS total_records, SUM(CASE WHEN status = 'PASS' THEN 1 ELSE 0 END) AS passed,
    SUM(CASE WHEN status = 'FAIL' THEN 1 ELSE 0 END) AS failed,
    SUM(CASE WHEN status = 'FLAGGED' THEN 1 ELSE 0 END) AS flagged
FROM group15.staging_clean_analysis;

-- 03. Dirty analysis import
SELECT COUNT(*) AS total_records, SUM(CASE WHEN UPPER(TRIM(flagged)) = 'TRUE'
        THEN 1 ELSE 0 END) AS flagged_true, SUM(CASE WHEN UPPER(TRIM(flagged)) = 'FALSE'
        THEN 1 ELSE 0 END) AS flagged_false, SUM(CASE WHEN flagged IS NULL
        THEN 1 ELSE 0 END) AS missing_flagged
FROM group15.staging_dirty_analysis;

-- 04. QC results import
SELECT COUNT(*) AS total_records, COUNT(DISTINCT file) AS unique_files,
    SUM(CASE WHEN status = 'PASS' THEN 1 ELSE 0 END) AS passed,
    SUM(CASE WHEN status = 'FAIL' THEN 1 ELSE 0 END) AS failed,
    SUM(CASE WHEN status = 'FLAGGED' THEN 1 ELSE 0 END) AS flagged
FROM group15.staging_qc_results;

-- 05. Parameter description import
SELECT COUNT(*) AS total_records, COUNT(DISTINCT impcParameterOrigId) AS unique_parameter_ids,
    MAX(CHAR_LENGTH(name)) AS longest_parameter_name,
    SUM(CASE WHEN impcParameterOrigId IN ('52110', '52400', '72182')
        THEN 1 ELSE 0 END) AS corrected_records
FROM group15.staging_parameter_description;

-- 06. Procedure import
SELECT COUNT(*) AS total_records, COUNT(DISTINCT impcParameterOrigId) AS unique_parameter_ids,
    COUNT(DISTINCT name) AS unique_procedure_names, SUM(CASE WHEN description IS NULL
        THEN 1 ELSE 0 END) AS missing_descriptions
FROM group15.staging_procedure;

-- 07. Disease information import
SELECT COUNT(*) AS total_records, COUNT(DISTINCT hgnc_id) AS unique_human_genes,
    COUNT(DISTINCT disease_term_id) AS unique_diseases,
    COUNT(DISTINCT mouse_genotype_ids) AS unique_genotypes, SUM(CASE WHEN mouse_genotype_ids IS NULL
        THEN 1 ELSE 0 END) AS missing_genotype_ids
FROM group15.staging_disease_information;

-- 08. Bespoke phenotype import
SELECT COUNT(*) AS total_records, COUNT(DISTINCT human_entrez_gene_id) AS unique_human_genes,
    COUNT(DISTINCT mgi_marker_accession_id) AS unique_mouse_genes,
    COUNT(DISTINCT mp_ids_raw) AS unique_mp_ids, SUM(CASE WHEN mp_ids_raw IS NULL
        THEN 1 ELSE 0 END) AS missing_mp_ids
FROM group15.staging_bespoke_phenotype;

-- 09. Chromosome import
SELECT COUNT(*) AS total_records, COUNT(DISTINCT ensembl_gene_id) AS unique_genes,
    COUNT(DISTINCT transcript_id) AS unique_transcripts, COUNT(DISTINCT exon_id) AS unique_exons,
    SUM(CASE WHEN gene_name IS NULL THEN 1 ELSE 0 END) AS missing_gene_names
FROM group15.staging_chrom1;

-- 10. Gene IDs and missing symbols
SELECT (SELECT COUNT(*)
     FROM group15.Gene) AS total_genes, (SELECT COUNT(DISTINCT gene_accession_id)
     FROM group15.Gene) AS unique_gene_ids, (SELECT COUNT(DISTINCT TRIM(gene_accession_id))
     FROM group15.staging_clean_analysis
     WHERE gene_accession_id IS NOT NULL AND TRIM(gene_accession_id) <> ''
       AND UPPER(TRIM(gene_accession_id)) <> 'NA' ) AS source_unique_genes, (SELECT COUNT(*)
     FROM group15.Gene
     WHERE gene_symbol IS NULL OR TRIM(gene_symbol) = '' ) AS missing_gene_symbols;

-- 11. Missing gene symbol details
SELECT g.gene_accession_id, g.gene_symbol, COUNT(s.staging_row_id) AS source_records
FROM group15.Gene AS g
LEFT JOIN group15.staging_clean_analysis AS s ON g.gene_accession_id = s.gene_accession_id
WHERE g.gene_symbol IS NULL OR TRIM(g.gene_symbol) = ''
GROUP BY g.gene_accession_id, g.gene_symbol;

-- 12. Parameter coverage
SELECT (SELECT COUNT(*)
     FROM group15.Parameter) AS total_parameters, (SELECT COUNT(DISTINCT parameter_stable_id)
     FROM group15.Parameter) AS unique_parameter_ids, (SELECT COUNT(DISTINCT TRIM(parameter_stable_id))
     FROM group15.staging_clean_analysis
     WHERE parameter_stable_id IS NOT NULL AND TRIM(parameter_stable_id) <> ''
       AND UPPER(TRIM(parameter_stable_id)) <> 'NA' ) AS source_unique_parameters, (SELECT COUNT(*)
     FROM group15.Parameter
     WHERE parameter_name IS NULL OR TRIM(parameter_name) = '' ) AS missing_parameter_names;

-- 13. Strain coverage
SELECT (SELECT COUNT(*)
     FROM group15.Strain) AS total_strains, (SELECT COUNT(DISTINCT strain_name)
     FROM group15.Strain) AS unique_strains, (SELECT COUNT(DISTINCT TRIM(strain_name))
     FROM group15.staging_clean_analysis
     WHERE strain_name IS NOT NULL AND TRIM(strain_name) <> '' AND UPPER(TRIM(strain_name)) <> 'NA'
    ) AS source_unique_strains;

-- 14. Allele counts
SELECT (SELECT COUNT(*)
     FROM group15.Allele) AS total_alleles, COUNT(DISTINCT TRIM(gene_accession_id), TRIM(allele_symbol)
    ) AS source_case_insensitive, COUNT(DISTINCT TRIM(gene_accession_id) COLLATE utf8mb4_bin,
        TRIM(allele_symbol) COLLATE utf8mb4_bin ) AS source_case_sensitive
FROM group15.staging_clean_analysis
WHERE gene_accession_id IS NOT NULL AND TRIM(gene_accession_id) <> ''
  AND UPPER(TRIM(gene_accession_id)) <> 'NA' AND allele_symbol IS NOT NULL AND TRIM(allele_symbol) <> ''
  AND UPPER(TRIM(allele_symbol)) <> 'NA';

-- 15. Allele spelling differences
SELECT gene_accession_id, COUNT(DISTINCT TRIM(allele_symbol) COLLATE utf8mb4_bin) AS distinct_spellings,
    GROUP_CONCAT( DISTINCT TRIM(allele_symbol) COLLATE utf8mb4_bin SEPARATOR ' | ' ) AS allele_variants
FROM group15.staging_clean_analysis
WHERE allele_symbol IS NOT NULL AND TRIM(allele_symbol) <> '' AND gene_accession_id IS NOT NULL
GROUP BY gene_accession_id, TRIM(allele_symbol)
HAVING COUNT(DISTINCT TRIM(allele_symbol) COLLATE utf8mb4_bin) > 1 LIMIT 10;

-- 16. Allele mapping
SELECT COUNT(*) AS total_records, COUNT(DISTINCT s.file) AS unique_files, SUM(CASE
        WHEN s.allele_symbol IS NULL OR TRIM(s.allele_symbol) = '' OR UPPER(TRIM(s.allele_symbol)) = 'NA'
        THEN 1 ELSE 0 END) AS missing_allele_symbols, SUM(CASE WHEN s.allele_symbol IS NOT NULL
          AND TRIM(s.allele_symbol) <> '' AND UPPER(TRIM(s.allele_symbol)) <> 'NA'
          AND a.allele_id IS NULL THEN 1 ELSE 0 END) AS unmatched_alleles
FROM group15.staging_clean_analysis AS s
LEFT JOIN group15.Allele AS a ON TRIM(s.gene_accession_id) = a.gene_accession_id
   AND TRIM(s.allele_symbol) = a.allele_symbol;

-- 17. Analysis status and completeness
SELECT COUNT(*) AS total_analyses, COUNT(DISTINCT file) AS unique_files, SUM(CASE WHEN status = 'PASS'
        THEN 1 ELSE 0 END) AS passed, SUM(CASE WHEN status = 'FAIL' THEN 1 ELSE 0 END) AS failed,
    SUM(CASE WHEN status = 'FLAGGED' THEN 1 ELSE 0 END) AS flagged, SUM(CASE WHEN allele_id IS NULL
        THEN 1 ELSE 0 END) AS missing_alleles, SUM(CASE WHEN parameter_stable_id IS NULL
        THEN 1 ELSE 0 END) AS missing_parameters, SUM(CASE WHEN p_value IS NULL
        THEN 1 ELSE 0 END) AS missing_or_invalid_pvalues
FROM group15.Analysis;

-- 18. Invalid or missing p-values
SELECT SUM(CASE WHEN p_value IS NULL THEN 1 ELSE 0 END) AS missing_or_invalid, SUM(CASE
        WHEN p_value_raw IS NULL OR TRIM(p_value_raw) = '' THEN 1 ELSE 0 END) AS missing_raw_pvalues,
    SUM(CASE WHEN p_value_raw IS NOT NULL AND TRIM(p_value_raw) <> '' AND p_value IS NULL THEN 1 ELSE 0
    END) AS invalid_raw_pvalues, SUM(CASE WHEN status = 'PASS' AND p_value IS NULL THEN 1 ELSE 0
    END) AS pass_with_invalid_pvalue
FROM group15.Analysis;

-- 19. LacZ records
SELECT COUNT(*) AS total_lacz_records, COUNT(DISTINCT analysis_row_id) AS unique_analyses,
    COUNT(DISTINCT tissue_name) AS unique_tissues, SUM(CASE WHEN expression_status IS NULL
          OR TRIM(expression_status) = '' THEN 1 ELSE 0 END) AS missing_expression_values
FROM group15.LacZResult;

-- 20. Procedure coverage
SELECT (SELECT COUNT(*)
     FROM group15.PhenotypeProcedure) AS total_procedures, (SELECT COUNT(DISTINCT procedure_name)
     FROM group15.PhenotypeProcedure) AS unique_procedures, (SELECT COUNT(DISTINCT TRIM(name))
     FROM group15.staging_procedure
     WHERE name IS NOT NULL AND TRIM(name) <> '' AND UPPER(TRIM(name)) <> 'NA'
    ) AS source_unique_procedures, (SELECT COUNT(*)
     FROM group15.PhenotypeProcedure
     WHERE description IS NULL OR TRIM(description) = '' ) AS missing_descriptions;

-- 21. Parameter definition relationships
SELECT COUNT(*) AS total_definitions, COUNT(DISTINCT impcParameterOrigId) AS unique_parameter_ids,
    SUM(CASE WHEN procedure_id IS NOT NULL THEN 1 ELSE 0 END) AS linked_procedures,
    SUM(CASE WHEN procedure_id IS NULL THEN 1 ELSE 0 END) AS unlinked_procedures,
    SUM(CASE WHEN parameter_stable_id IS NOT NULL THEN 1 ELSE 0 END) AS linked_parameters,
    SUM(CASE WHEN parameter_stable_id IS NULL THEN 1 ELSE 0 END) AS unlinked_parameters
FROM group15.ParameterDefinition;

-- 22. Source validation
SELECT COUNT(*) AS total_analysis_parameters, SUM(CASE WHEN EXISTS (
            SELECT 1
            FROM group15.ParameterDefinition AS pd
            WHERE pd.parameter_stable_id = p.parameter_stable_id ) THEN 1 ELSE 0
    END) AS parameters_with_definition, SUM(CASE WHEN NOT EXISTS (
            SELECT 1
            FROM group15.ParameterDefinition AS pd
            WHERE pd.parameter_stable_id = p.parameter_stable_id ) THEN 1 ELSE 0
    END) AS parameters_without_definition
FROM group15.Parameter AS p;

-- 23. Candidate mapping ambiguity
WITH candidate_matches AS (
    SELECT p.parameter_stable_id AS analysis_parameter_id, pd.impcParameterOrigId AS definition_id,
        pd.procedure_id
    FROM group15.Parameter AS p
    JOIN group15.ParameterDefinition AS pd ON pd.source_parameter_id = CONCAT( 'IMPC_', SUBSTRING(
                p.parameter_stable_id, LOCATE('_', p.parameter_stable_id) + 1 ) )
        AND LOWER(TRIM(pd.parameter_name)) = LOWER(TRIM(p.parameter_name))
    WHERE NOT EXISTS (
        SELECT 1
        FROM group15.ParameterDefinition AS d
        WHERE d.parameter_stable_id = p.parameter_stable_id ) ), mapping_summary AS (
    SELECT analysis_parameter_id, COUNT(DISTINCT definition_id) AS definition_count,
        COUNT(DISTINCT procedure_id) AS procedure_count
    FROM candidate_matches
    GROUP BY analysis_parameter_id )
SELECT COUNT(*) AS candidate_parameters, SUM(CASE WHEN definition_count = 1
        THEN 1 ELSE 0 END) AS single_definition, SUM(CASE WHEN definition_count > 1
        THEN 1 ELSE 0 END) AS multiple_definitions, SUM(CASE WHEN procedure_count > 1
        THEN 1 ELSE 0 END) AS multiple_procedures
FROM mapping_summary;

-- 24. Parameter mapping counts and methods
SELECT COUNT(*) AS total_mappings,
    COUNT(DISTINCT parameter_stable_id) AS unique_analysis_parameters,
    COUNT(DISTINCT impcParameterOrigId) AS unique_metadata_definitions, SUM(CASE WHEN mapping_method = 'EXACT_ID'
        THEN 1 ELSE 0 END) AS exact_mappings, SUM(CASE WHEN mapping_method = 'PREFIX_AND_NAME'
        THEN 1 ELSE 0 END) AS alternative_mappings, COUNT(DISTINCT CASE
        WHEN mapping_method = 'PREFIX_AND_NAME' THEN parameter_stable_id END) AS alternative_parameters,
    COUNT(DISTINCT CASE WHEN mapping_method = 'PREFIX_AND_NAME' THEN impcParameterOrigId
    END) AS alternative_definitions,
    SUM(CASE WHEN mapping_method NOT IN ('EXACT_ID', 'PREFIX_AND_NAME') OR mapping_method IS NULL THEN 1 ELSE 0 END) AS unexpected_methods
FROM group15.ParameterDefinitionMap;

-- 25. Imaging group coverage
SELECT COUNT(*) AS total_imaging_parameters, SUM(CASE WHEN p.parameter_stable_id REGEXP '(^|_)XRY_'
        THEN 1 ELSE 0 END) AS xry_parameters, SUM(CASE WHEN p.parameter_stable_id REGEXP '(^|_)DXA_'
        THEN 1 ELSE 0 END) AS dxa_parameters
FROM group15.ParameterGroupMember AS pgm
JOIN group15.ParameterGroup AS pg ON pgm.group_id = pg.group_id
JOIN group15.Parameter AS p ON pgm.parameter_stable_id = p.parameter_stable_id
WHERE pg.group_name = 'Images';

-- 26. All parameter groups
SELECT pg.group_name, COUNT(pgm.parameter_stable_id) AS parameter_count
FROM group15.ParameterGroup AS pg
LEFT JOIN group15.ParameterGroupMember AS pgm ON pg.group_id = pgm.group_id
GROUP BY pg.group_id, pg.group_name
ORDER BY pg.group_name;

-- 27. Source HGNC identifiers
SELECT COUNT(DISTINCT hgnc_id) AS unique_hgnc_ids, SUM(CASE WHEN hgnc_id IS NULL OR TRIM(hgnc_id) = ''
        THEN 1 ELSE 0 END) AS missing_hgnc_records, (
        SELECT COUNT(*)
        FROM (
            SELECT hgnc_id
            FROM group15.staging_disease_information
            WHERE hgnc_id IS NOT NULL AND TRIM(hgnc_id) <> ''
            GROUP BY hgnc_id
            HAVING COUNT(DISTINCT human_gene_symbol) > 1 ) AS conflicts ) AS conflicting_gene_symbols
FROM group15.staging_disease_information;

-- 28. Human gene IDs
SELECT (SELECT COUNT(*)
     FROM group15.HumanGene) AS total_human_genes, (SELECT COUNT(DISTINCT hgnc_id)
     FROM group15.HumanGene) AS unique_hgnc_ids, (SELECT COUNT(DISTINCT TRIM(hgnc_id))
     FROM group15.staging_disease_information
     WHERE hgnc_id IS NOT NULL AND TRIM(hgnc_id) <> '' AND UPPER(TRIM(hgnc_id)) <> 'NA'
    ) AS source_unique_hgnc_ids, (SELECT COUNT(*)
     FROM group15.HumanGene
     WHERE human_gene_symbol IS NULL OR TRIM(human_gene_symbol) = '' ) AS missing_gene_symbols,
    (SELECT COUNT(*)
     FROM group15.HumanGene
     WHERE human_gene_name IS NULL OR TRIM(human_gene_name) = '' ) AS missing_gene_names;

-- 29. Disease coverage
SELECT (SELECT COUNT(*)
     FROM group15.Disease) AS total_diseases, (SELECT COUNT(DISTINCT doid)
     FROM group15.Disease) AS unique_disease_ids, (SELECT COUNT(DISTINCT TRIM(disease_term_id))
     FROM group15.staging_disease_information
     WHERE disease_term_id IS NOT NULL AND TRIM(disease_term_id) <> ''
       AND UPPER(TRIM(disease_term_id)) <> 'NA' ) AS source_unique_diseases, (SELECT COUNT(*)
     FROM group15.Disease
     WHERE disease_name IS NULL OR TRIM(disease_name) = '' ) AS missing_disease_names;

-- 30. Disease mouse gene mapping
SELECT COUNT(DISTINCT CASE WHEN s.mouse_gene_mgi_id IS NOT NULL AND TRIM(s.mouse_gene_mgi_id) <> ''
             AND UPPER(TRIM(s.mouse_gene_mgi_id)) <> 'NA' THEN TRIM(s.mouse_gene_mgi_id) END
    ) AS source_mouse_genes, COUNT(DISTINCT CASE WHEN g.gene_accession_id IS NOT NULL
            THEN TRIM(s.mouse_gene_mgi_id) END ) AS matched_mouse_genes, COUNT(DISTINCT CASE
            WHEN g.gene_accession_id IS NULL AND s.mouse_gene_mgi_id IS NOT NULL
             AND TRIM(s.mouse_gene_mgi_id) <> '' AND UPPER(TRIM(s.mouse_gene_mgi_id)) <> 'NA'
            THEN TRIM(s.mouse_gene_mgi_id) END ) AS unmatched_mouse_genes
FROM group15.staging_disease_information AS s
LEFT JOIN group15.Gene AS g ON TRIM(s.mouse_gene_mgi_id) = g.gene_accession_id;

-- 31. Gene disease associations
SELECT (SELECT COUNT(*)
     FROM group15.GeneDisease) AS total_associations, (SELECT COUNT(*)
     FROM (
         SELECT DISTINCT h.human_gene_id, g.gene_accession_id, d.doid
         FROM group15.staging_disease_information AS s
         JOIN group15.HumanGene AS h ON TRIM(s.hgnc_id) = h.hgnc_id
         JOIN group15.Gene AS g ON TRIM(s.mouse_gene_mgi_id) = g.gene_accession_id
         JOIN group15.Disease AS d ON TRIM(s.disease_term_id) = d.doid
     ) AS source_pairs) AS source_unique_associations, (SELECT COUNT(DISTINCT human_gene_id)
     FROM group15.GeneDisease) AS linked_human_genes, (SELECT COUNT(DISTINCT gene_accession_id)
     FROM group15.GeneDisease) AS linked_mouse_genes, (SELECT COUNT(DISTINCT doid)
     FROM group15.GeneDisease) AS linked_diseases;

-- 32. Disease genotype conflicts
WITH genotype_pairs AS (
    SELECT TRIM(disease_term_id) AS doid, TRIM(mouse_genotype_ids) AS genotype_id,
        COUNT(DISTINCT mouse_gene_mgi_id) AS mouse_gene_count, COUNT(DISTINCT mouse_gene_symbol)
            AS mouse_symbol_count
    FROM group15.staging_disease_information
    WHERE disease_term_id IS NOT NULL AND TRIM(disease_term_id) <> '' AND mouse_genotype_ids IS NOT NULL
      AND TRIM(mouse_genotype_ids) <> '' AND UPPER(TRIM(mouse_genotype_ids)) <> 'NA'
    GROUP BY TRIM(disease_term_id), TRIM(mouse_genotype_ids) )
SELECT COUNT(*) AS unique_disease_genotype_pairs, SUM(CASE WHEN mouse_gene_count > 1
        THEN 1 ELSE 0 END) AS conflicting_mouse_genes, SUM(CASE WHEN mouse_symbol_count > 1
        THEN 1 ELSE 0 END) AS conflicting_gene_symbols, SUM(CASE WHEN mouse_gene_count = 0
        THEN 1 ELSE 0 END) AS missing_mouse_gene_ids
FROM genotype_pairs;

-- 33. Disease genotype coverage
SELECT (SELECT COUNT(*)
     FROM group15.DiseaseGenotype) AS total_associations, (SELECT COUNT(*)
     FROM (
         SELECT DISTINCT TRIM(s.disease_term_id) AS doid, TRIM(s.mouse_genotype_ids) AS genotype_id
         FROM group15.staging_disease_information AS s
         JOIN group15.Disease AS d ON TRIM(s.disease_term_id) = d.doid
         WHERE s.mouse_genotype_ids IS NOT NULL AND TRIM(s.mouse_genotype_ids) <> ''
           AND UPPER(TRIM(s.mouse_genotype_ids)) <> 'NA'
     ) AS source_pairs) AS source_unique_associations, (SELECT COUNT(DISTINCT genotype_id)
     FROM group15.DiseaseGenotype) AS unique_genotypes, (SELECT COUNT(*)
     FROM group15.DiseaseGenotype
     WHERE genotype_id IS NULL OR TRIM(genotype_id) = '' ) AS missing_genotype_ids;

-- 34. Bespoke human identifiers
WITH bespoke_human AS (
    SELECT DISTINCT TRIM(human_entrez_gene_id) AS entrez_id
    FROM group15.staging_bespoke_phenotype
    WHERE human_entrez_gene_id IS NOT NULL AND TRIM(human_entrez_gene_id) <> ''
      AND UPPER(TRIM(human_entrez_gene_id)) <> 'NA' ), bespoke_mouse AS (
    SELECT DISTINCT TRIM(mgi_marker_accession_id) AS mgi_id
    FROM group15.staging_bespoke_phenotype
    WHERE mgi_marker_accession_id IS NOT NULL AND TRIM(mgi_marker_accession_id) <> ''
      AND UPPER(TRIM(mgi_marker_accession_id)) <> 'NA' )
SELECT (SELECT COUNT(*)
     FROM bespoke_human) AS unique_human_genes, (SELECT COUNT(*)
     FROM bespoke_mouse) AS unique_mouse_genes, (SELECT COUNT(*)
     FROM bespoke_mouse AS b
     JOIN group15.Gene AS g ON b.mgi_id = g.gene_accession_id ) AS existing_mouse_genes, (SELECT COUNT(*)
     FROM bespoke_mouse AS b
     LEFT JOIN group15.Gene AS g ON b.mgi_id = g.gene_accession_id
     WHERE g.gene_accession_id IS NULL ) AS additional_mouse_genes;

-- 35. Bespoke mouse identifiers
WITH source_genes AS (
    SELECT TRIM(mgi_marker_accession_id) AS gene_accession_id, COUNT(DISTINCT CASE
                WHEN mouse_marker_symbol IS NOT NULL AND TRIM(mouse_marker_symbol) <> ''
                 AND UPPER(TRIM(mouse_marker_symbol)) <> 'NA' THEN LOWER(TRIM(mouse_marker_symbol)) END
        ) AS symbol_variants
    FROM group15.staging_bespoke_phenotype
    WHERE mgi_marker_accession_id IS NOT NULL AND TRIM(mgi_marker_accession_id) <> ''
      AND UPPER(TRIM(mgi_marker_accession_id)) <> 'NA'
    GROUP BY TRIM(mgi_marker_accession_id) )
SELECT COUNT(*) AS additional_mouse_genes, SUM(CASE WHEN s.symbol_variants = 0
        THEN 1 ELSE 0 END) AS missing_gene_symbols, SUM(CASE WHEN s.symbol_variants > 1
        THEN 1 ELSE 0 END) AS conflicting_gene_symbols
FROM source_genes AS s
LEFT JOIN group15.Gene AS g ON s.gene_accession_id = g.gene_accession_id
WHERE g.gene_accession_id IS NULL;

-- 36. Integrated mouse gene coverage
SELECT (SELECT COUNT(*)
     FROM group15.Gene) AS total_genes, (SELECT COUNT(DISTINCT gene_accession_id)
     FROM group15.Gene) AS unique_gene_ids, (SELECT COUNT(DISTINCT TRIM(s.gene_accession_id))
     FROM group15.staging_clean_analysis AS s
     JOIN group15.Gene AS g ON TRIM(s.gene_accession_id) = g.gene_accession_id ) AS matched_impc_genes,
    (SELECT COUNT(DISTINCT TRIM(s.mouse_gene_mgi_id))
     FROM group15.staging_disease_information AS s
     JOIN group15.Gene AS g ON TRIM(s.mouse_gene_mgi_id) = g.gene_accession_id
    ) AS matched_disease_genes, (SELECT COUNT(DISTINCT TRIM(s.mgi_marker_accession_id))
     FROM group15.staging_bespoke_phenotype AS s
     JOIN group15.Gene AS g ON TRIM(s.mgi_marker_accession_id) = g.gene_accession_id
    ) AS matched_bespoke_genes;

-- 37. HGNC and Entrez candidate ambiguity
WITH candidate_matches AS (
    SELECT DISTINCT TRIM(b.human_entrez_gene_id) AS entrez_id, h.human_gene_id
    FROM group15.staging_bespoke_phenotype AS b
    JOIN group15.HumanGene AS h ON LOWER(TRIM(b.human_marker_symbol)) = LOWER(TRIM(h.human_gene_symbol))
    WHERE b.human_entrez_gene_id IS NOT NULL AND TRIM(b.human_entrez_gene_id) <> ''
      AND UPPER(TRIM(b.human_entrez_gene_id)) <> 'NA' AND b.human_marker_symbol IS NOT NULL
      AND TRIM(b.human_marker_symbol) <> '' ), entrez_matches AS (
    SELECT entrez_id, COUNT(DISTINCT human_gene_id) AS hgnc_count
    FROM candidate_matches
    GROUP BY entrez_id ), hgnc_matches AS (
    SELECT human_gene_id, COUNT(DISTINCT entrez_id) AS entrez_count
    FROM candidate_matches
    GROUP BY human_gene_id )
SELECT (SELECT COUNT(*)
     FROM candidate_matches) AS candidate_pairs, (SELECT COUNT(*)
     FROM entrez_matches) AS matched_entrez_ids, (SELECT COUNT(*)
     FROM entrez_matches
     WHERE hgnc_count > 1) AS ambiguous_entrez_ids, (SELECT COUNT(*)
     FROM hgnc_matches
     WHERE entrez_count > 1) AS ambiguous_hgnc_genes;

-- 38. Human identifier coverage and duplicates
SELECT COUNT(*) AS total_human_genes, COUNT(DISTINCT hgnc_id) AS unique_hgnc_ids,
    COUNT(DISTINCT entrez_id) AS unique_entrez_ids, SUM(CASE WHEN entrez_id IS NULL
          OR TRIM(entrez_id) = '' THEN 1 ELSE 0 END) AS missing_entrez_ids,
    COUNT(entrez_id) - COUNT(DISTINCT entrez_id) AS duplicate_entrez_ids,
    SUM(CASE WHEN hgnc_id IS NULL THEN 1 ELSE 0 END) AS genes_without_hgnc_id,
    SUM(CASE WHEN entrez_id IS NULL THEN 1 ELSE 0 END) AS genes_without_entrez_id
FROM group15.HumanGene;

-- 39. Bespoke human symbol conflicts
WITH source_genes AS (
    SELECT TRIM(human_entrez_gene_id) AS entrez_id, COUNT(DISTINCT CASE
                WHEN human_marker_symbol IS NOT NULL AND TRIM(human_marker_symbol) <> ''
                 AND UPPER(TRIM(human_marker_symbol)) <> 'NA' THEN LOWER(TRIM(human_marker_symbol)) END
        ) AS symbol_variants
    FROM group15.staging_bespoke_phenotype
    WHERE human_entrez_gene_id IS NOT NULL AND TRIM(human_entrez_gene_id) <> ''
      AND UPPER(TRIM(human_entrez_gene_id)) <> 'NA'
    GROUP BY TRIM(human_entrez_gene_id) )
SELECT COUNT(*) AS additional_human_genes, SUM(CASE WHEN s.symbol_variants = 0
        THEN 1 ELSE 0 END) AS missing_gene_symbols, SUM(CASE WHEN s.symbol_variants > 1
        THEN 1 ELSE 0 END) AS conflicting_gene_symbols
FROM source_genes AS s
LEFT JOIN group15.HumanGene AS h ON s.entrez_id = h.entrez_id
WHERE h.human_gene_id IS NULL;

-- 40. Phenotype terms
SELECT COUNT(*) AS total_phenotype_terms, COUNT(DISTINCT phenotype_id) AS unique_phenotype_ids, SUM(CASE
        WHEN phenotype_id IS NULL OR TRIM(phenotype_id) = '' THEN 1 ELSE 0 END) AS missing_phenotype_ids,
    SUM(CASE WHEN phenotype_name IS NULL THEN 1 ELSE 0 END) AS terms_without_names, SUM(CASE
        WHEN description IS NULL THEN 1 ELSE 0 END) AS terms_without_descriptions
FROM group15.PhenotypeTerm;

-- 41. Human mouse phenotype pairs
WITH expected_pairs AS (
    SELECT DISTINCT h.human_gene_id, g.gene_accession_id
    FROM group15.staging_bespoke_phenotype AS s
    JOIN group15.HumanGene AS h ON TRIM(s.human_entrez_gene_id) = h.entrez_id
    JOIN group15.Gene AS g ON TRIM(s.mgi_marker_accession_id) = g.gene_accession_id )
SELECT (SELECT COUNT(*)
     FROM expected_pairs) AS expected_pairs, (SELECT COUNT(*)
     FROM group15.HumanPhenotype) AS stored_pairs, (SELECT COUNT(*)
     FROM expected_pairs AS e
     LEFT JOIN group15.HumanPhenotype AS hp ON e.human_gene_id = hp.human_gene_id
      AND e.gene_accession_id = hp.gene_accession_id
     WHERE hp.human_gene_id IS NULL) AS missing_pairs, (SELECT COUNT(*)
     FROM group15.HumanPhenotype
     WHERE impc_overlap = TRUE) AS impc_overlap_true, (SELECT COUNT(*)
     FROM group15.HumanPhenotype
     WHERE impc_overlap = FALSE) AS impc_overlap_false;

-- 42. Phenotype member coverage
WITH expected_members AS (
    SELECT DISTINCT h.human_gene_id, g.gene_accession_id, pt.phenotype_id
    FROM group15.staging_bespoke_phenotype AS s
    JOIN group15.HumanGene AS h ON TRIM(s.human_entrez_gene_id) = h.entrez_id
    JOIN group15.Gene AS g ON TRIM(s.mgi_marker_accession_id) = g.gene_accession_id
    JOIN group15.PhenotypeTerm AS pt ON TRIM(s.mp_ids_raw) = pt.phenotype_id )
SELECT (SELECT COUNT(*)
     FROM expected_members) AS expected_members, (SELECT COUNT(*)
     FROM group15.HumanPhenotypeMember) AS stored_members, (SELECT COUNT(*)
     FROM expected_members AS e
     LEFT JOIN group15.HumanPhenotypeMember AS m ON e.human_gene_id = m.human_gene_id
      AND e.gene_accession_id = m.gene_accession_id AND e.phenotype_id = m.phenotype_id
     WHERE m.human_gene_id IS NULL) AS missing_members, (SELECT COUNT(DISTINCT phenotype_id)
     FROM group15.HumanPhenotypeMember) AS linked_phenotype_terms;

-- 43. Source Ensembl gene annotations
WITH source_genes AS (
    SELECT TRIM(ensembl_gene_id) AS ensembl_gene_id, COUNT(DISTINCT CASE WHEN gene_name IS NOT NULL
                 AND TRIM(gene_name) <> '' AND UPPER(TRIM(gene_name)) <> 'NA' THEN LOWER(TRIM(gene_name))
            END ) AS name_variants
    FROM group15.staging_chrom1
    WHERE ensembl_gene_id IS NOT NULL AND TRIM(ensembl_gene_id) <> ''
      AND UPPER(TRIM(ensembl_gene_id)) <> 'NA'
    GROUP BY TRIM(ensembl_gene_id) )
SELECT COUNT(*) AS unique_ensembl_genes, COALESCE(SUM( CASE WHEN name_variants = 0 THEN 1 ELSE 0 END
    ), 0) AS genes_without_names, COALESCE(SUM( CASE WHEN name_variants > 1 THEN 1 ELSE 0 END
    ), 0) AS genes_with_conflicting_names, (
        SELECT COUNT(*)
        FROM group15.staging_chrom1
        WHERE ensembl_gene_id IS NULL OR TRIM(ensembl_gene_id) = ''
           OR UPPER(TRIM(ensembl_gene_id)) = 'NA' ) AS rows_missing_gene_ids
FROM source_genes;

-- 44. Stored Ensembl genes
SELECT (SELECT COUNT(*)
     FROM group15.EnsemblGene) AS total_genes, (SELECT COUNT(DISTINCT ensembl_gene_id)
     FROM group15.EnsemblGene) AS unique_gene_ids, (SELECT COUNT(*)
     FROM group15.EnsemblGene
     WHERE gene_name IS NULL) AS genes_without_names, (SELECT COUNT(*)
     FROM group15.EnsemblGene
     WHERE chromosome IS NULL OR chromosome <> '1') AS incorrect_chromosome, (SELECT COUNT(*)
     FROM (
         SELECT DISTINCT TRIM(ensembl_gene_id) AS gene_id
         FROM group15.staging_chrom1
         WHERE ensembl_gene_id IS NOT NULL AND TRIM(ensembl_gene_id) <> ''
           AND UPPER(TRIM(ensembl_gene_id)) <> 'NA' ) AS s
     LEFT JOIN group15.EnsemblGene AS eg ON s.gene_id = eg.ensembl_gene_id
     WHERE eg.ensembl_gene_id IS NULL ) AS missing_source_genes;

-- 45. Source transcript integrity
WITH source_transcripts AS (
    SELECT TRIM(transcript_id) AS transcript_id, COUNT(DISTINCT CASE WHEN ensembl_gene_id IS NOT NULL
                 AND TRIM(ensembl_gene_id) <> '' AND UPPER(TRIM(ensembl_gene_id)) <> 'NA'
                THEN TRIM(ensembl_gene_id) END ) AS gene_count, MAX( CASE
                WHEN ensembl_gene_id IS NOT NULL AND TRIM(ensembl_gene_id) <> ''
                 AND UPPER(TRIM(ensembl_gene_id)) <> 'NA' THEN TRIM(ensembl_gene_id) END
        ) AS ensembl_gene_id
    FROM group15.staging_chrom1
    WHERE transcript_id IS NOT NULL AND TRIM(transcript_id) <> '' AND UPPER(TRIM(transcript_id)) <> 'NA'
    GROUP BY TRIM(transcript_id) )
SELECT COUNT(*) AS unique_transcripts, COALESCE(SUM( CASE WHEN s.gene_count = 0 THEN 1 ELSE 0 END
    ), 0) AS transcripts_without_gene_ids, COALESCE(SUM( CASE WHEN s.gene_count > 1 THEN 1 ELSE 0 END
    ), 0) AS transcripts_with_multiple_genes, COALESCE(SUM( CASE WHEN s.gene_count = 1
          AND eg.ensembl_gene_id IS NULL THEN 1 ELSE 0 END ), 0) AS missing_parent_genes, (
        SELECT COUNT(*)
        FROM group15.staging_chrom1
        WHERE transcript_id IS NULL OR TRIM(transcript_id) = '' OR UPPER(TRIM(transcript_id)) = 'NA'
    ) AS rows_missing_transcript_ids
FROM source_transcripts AS s
LEFT JOIN group15.EnsemblGene AS eg ON s.ensembl_gene_id = eg.ensembl_gene_id;

-- 46. IMPC overlap flags
SELECT COUNT(*) AS incorrect_overlap_flags
FROM group15.HumanPhenotype AS hp
WHERE hp.impc_overlap <> CASE WHEN EXISTS (
            SELECT 1
            FROM group15.Analysis AS a
            WHERE a.gene_accession_id = hp.gene_accession_id ) THEN 1 ELSE 0 END;

-- 47. Stored transcript coverage
SELECT (SELECT COUNT(*)
     FROM group15.Transcript) AS total_transcripts, (SELECT COUNT(DISTINCT transcript_id)
     FROM group15.Transcript) AS unique_transcript_ids, (SELECT COUNT(*)
     FROM group15.Transcript AS t
     LEFT JOIN group15.EnsemblGene AS eg ON t.ensembl_gene_id = eg.ensembl_gene_id
     WHERE eg.ensembl_gene_id IS NULL) AS missing_parent_genes, (SELECT COUNT(*)
     FROM (
         SELECT DISTINCT TRIM(transcript_id) AS transcript_id
         FROM group15.staging_chrom1
         WHERE transcript_id IS NOT NULL AND TRIM(transcript_id) <> ''
           AND UPPER(TRIM(transcript_id)) <> 'NA' ) AS s
     LEFT JOIN group15.Transcript AS t ON s.transcript_id = t.transcript_id
     WHERE t.transcript_id IS NULL) AS missing_source_transcripts;

-- 48. Source exon coordinates
WITH source_exons AS (
    SELECT TRIM(exon_id) AS exon_id, COUNT(DISTINCT CONCAT( COALESCE(CAST(exon_start AS CHAR), 'NULL'),
            '|', COALESCE(CAST(exon_end AS CHAR), 'NULL') )) AS coordinate_variants
    FROM group15.staging_chrom1
    WHERE exon_id IS NOT NULL AND TRIM(exon_id) <> '' AND UPPER(TRIM(exon_id)) <> 'NA'
    GROUP BY TRIM(exon_id) )
SELECT (SELECT COUNT(*)
     FROM source_exons) AS unique_exons, (SELECT COUNT(*)
     FROM source_exons
     WHERE coordinate_variants > 1) AS exons_with_conflicting_coordinates, (SELECT COUNT(*)
     FROM group15.staging_chrom1
     WHERE exon_id IS NULL OR TRIM(exon_id) = '' OR UPPER(TRIM(exon_id)) = 'NA')
        AS rows_missing_exon_ids, (SELECT COUNT(*)
     FROM group15.staging_chrom1
     WHERE exon_start IS NULL OR exon_end IS NULL OR CAST(exon_start AS UNSIGNED) = 0
        OR CAST(exon_end AS UNSIGNED) = 0 OR CAST(exon_start AS UNSIGNED) > CAST(exon_end AS UNSIGNED))
        AS invalid_coordinate_rows;

-- 49. Stored exon coverage
WITH source_exons AS (
    SELECT TRIM(exon_id) AS exon_id, MIN(CAST(exon_start AS UNSIGNED)) AS source_start,
        MAX(CAST(exon_end AS UNSIGNED)) AS source_end
    FROM group15.staging_chrom1
    WHERE exon_id IS NOT NULL AND TRIM(exon_id) <> '' AND UPPER(TRIM(exon_id)) <> 'NA'
    GROUP BY TRIM(exon_id) )
SELECT (SELECT COUNT(*)
     FROM group15.Exon) AS total_exons, (SELECT COUNT(DISTINCT exon_id)
     FROM group15.Exon) AS unique_exon_ids, SUM(CASE WHEN e.exon_id IS NULL THEN 1 ELSE 0
    END) AS missing_source_exons, SUM(CASE WHEN e.exon_id IS NOT NULL AND (e.exon_start <> s.source_start
           OR e.exon_end <> s.source_end) THEN 1 ELSE 0 END) AS incorrect_coordinates
FROM source_exons AS s
LEFT JOIN group15.Exon AS e ON s.exon_id = e.exon_id;

-- 50. Source transcript exon relationship integrity
WITH source_pairs AS (
    SELECT TRIM(transcript_id) AS transcript_id, TRIM(exon_id) AS exon_id,
        COUNT(DISTINCT exon_rank) AS rank_variants
    FROM group15.staging_chrom1
    WHERE transcript_id IS NOT NULL AND TRIM(transcript_id) <> '' AND UPPER(TRIM(transcript_id)) <> 'NA'
      AND exon_id IS NOT NULL AND TRIM(exon_id) <> '' AND UPPER(TRIM(exon_id)) <> 'NA'
    GROUP BY TRIM(transcript_id), TRIM(exon_id) )
SELECT COUNT(*) AS unique_transcript_exon_pairs, SUM(CASE WHEN t.transcript_id IS NULL THEN 1 ELSE 0
    END) AS missing_transcripts, SUM(CASE WHEN e.exon_id IS NULL THEN 1 ELSE 0 END) AS missing_exons,
    SUM(CASE WHEN s.rank_variants = 0 THEN 1 ELSE 0 END) AS pairs_without_ranks, SUM(CASE
        WHEN s.rank_variants > 1 THEN 1 ELSE 0 END) AS conflicting_exon_ranks
FROM source_pairs AS s
LEFT JOIN group15.Transcript AS t ON s.transcript_id = t.transcript_id
LEFT JOIN group15.Exon AS e ON s.exon_id = e.exon_id;

-- 51. Source exon rank validation
WITH source_pairs AS (
    SELECT DISTINCT TRIM(transcript_id) AS transcript_id, TRIM(exon_id) AS exon_id,
        TRIM(CAST(exon_rank AS CHAR)) AS rank_value
    FROM group15.staging_chrom1
    WHERE transcript_id IS NOT NULL AND TRIM(transcript_id) <> '' AND exon_id IS NOT NULL
      AND TRIM(exon_id) <> '' ), rank_conflicts AS (
    SELECT transcript_id, rank_value
    FROM source_pairs
    WHERE rank_value REGEXP '^[0-9]+$' AND CAST(rank_value AS UNSIGNED) > 0
    GROUP BY transcript_id, rank_value
    HAVING COUNT(DISTINCT exon_id) > 1 )
SELECT COUNT(*) AS total_pairs, COALESCE(SUM( CASE WHEN rank_value IS NULL OR rank_value = ''
        THEN 1 ELSE 0 END ), 0) AS missing_ranks, COALESCE(SUM( CASE WHEN rank_value IS NOT NULL
               AND rank_value <> '' AND rank_value NOT REGEXP '^[0-9]+$' THEN 1 ELSE 0 END
    ), 0) AS non_numeric_ranks, COALESCE(SUM( CASE WHEN rank_value REGEXP '^[0-9]+$' AND (
                   CAST(rank_value AS UNSIGNED) = 0 OR CAST(rank_value AS UNSIGNED) > 4294967295 )
        THEN 1 ELSE 0 END ), 0) AS ranks_out_of_range, (SELECT COUNT(*)
     FROM rank_conflicts) AS duplicate_rank_assignments
FROM source_pairs;

-- 52. Stored transcript exon coverage and ranks
WITH expected_pairs AS (
    SELECT DISTINCT TRIM(transcript_id) AS transcript_id, TRIM(exon_id) AS exon_id,
        CAST(exon_rank AS UNSIGNED) AS exon_rank
    FROM group15.staging_chrom1
    WHERE transcript_id IS NOT NULL AND TRIM(transcript_id) <> '' AND UPPER(TRIM(transcript_id)) <> 'NA'
      AND exon_id IS NOT NULL AND TRIM(exon_id) <> '' AND UPPER(TRIM(exon_id)) <> 'NA' ),
source_check AS (
    SELECT COUNT(*) AS expected_pairs, SUM(CASE WHEN te.transcript_id IS NULL THEN 1 ELSE 0
        END) AS missing_pairs, SUM(CASE WHEN te.transcript_id IS NOT NULL AND te.exon_rank <> s.exon_rank
            THEN 1 ELSE 0 END) AS incorrect_exon_ranks
    FROM expected_pairs AS s
    LEFT JOIN group15.TranscriptExon AS te ON s.transcript_id = te.transcript_id
       AND s.exon_id = te.exon_id ), stored_check AS (
    SELECT COUNT(*) AS stored_pairs, SUM(CASE WHEN s.transcript_id IS NULL THEN 1 ELSE 0
        END) AS unexpected_pairs
    FROM group15.TranscriptExon AS te
    LEFT JOIN expected_pairs AS s ON te.transcript_id = s.transcript_id AND te.exon_id = s.exon_id )
SELECT sc.expected_pairs, st.stored_pairs, sc.missing_pairs, sc.incorrect_exon_ranks, st.unexpected_pairs
FROM source_check AS sc
CROSS JOIN stored_check AS st;

-- 53. Required schema tables
WITH required_tables AS (
    SELECT 'Gene' AS table_name UNION ALL
    SELECT 'Parameter' UNION ALL
    SELECT 'Strain' UNION ALL
    SELECT 'Allele' UNION ALL
    SELECT 'Analysis' UNION ALL
    SELECT 'Tissue' UNION ALL
    SELECT 'LacZResult' UNION ALL
    SELECT 'PhenotypeProcedure' UNION ALL
    SELECT 'ParameterDefinition' UNION ALL
    SELECT 'ParameterDefinitionMap' UNION ALL
    SELECT 'ParameterGroup' UNION ALL
    SELECT 'ParameterGroupMember' UNION ALL
    SELECT 'HumanGene' UNION ALL
    SELECT 'Disease' UNION ALL
    SELECT 'GeneDisease' UNION ALL
    SELECT 'DiseaseGenotype' UNION ALL
    SELECT 'HumanPhenotype' UNION ALL
    SELECT 'PhenotypeTerm' UNION ALL
    SELECT 'HumanPhenotypeMember' UNION ALL
    SELECT 'EnsemblGene' UNION ALL
    SELECT 'Transcript' UNION ALL
    SELECT 'Exon' UNION ALL
    SELECT 'TranscriptExon' UNION ALL
    SELECT 'GeneIdentifierMap' UNION ALL
    SELECT 'staging_clean_analysis' UNION ALL
    SELECT 'staging_dirty_analysis' UNION ALL
    SELECT 'staging_qc_results' UNION ALL
    SELECT 'staging_parameter_description' UNION ALL
    SELECT 'staging_procedure' UNION ALL
    SELECT 'staging_disease_information' UNION ALL
    SELECT 'staging_bespoke_phenotype' UNION ALL
    SELECT 'staging_chrom1' )
SELECT (SELECT COUNT(*)
     FROM required_tables) AS required_tables, (SELECT COUNT(*)
     FROM required_tables AS r
     JOIN information_schema.TABLES AS t ON t.TABLE_SCHEMA = 'group15' AND t.TABLE_NAME = r.table_name
      AND t.TABLE_TYPE = 'BASE TABLE') AS existing_required_tables, (SELECT COUNT(*)
     FROM required_tables AS r
     LEFT JOIN information_schema.TABLES AS t ON t.TABLE_SCHEMA = 'group15'
      AND t.TABLE_NAME = r.table_name AND t.TABLE_TYPE = 'BASE TABLE'
     WHERE t.TABLE_NAME IS NULL) AS missing_required_tables, (SELECT COUNT(*)
     FROM information_schema.REFERENTIAL_CONSTRAINTS
     WHERE CONSTRAINT_SCHEMA = 'group15') AS foreign_key_constraints;

-- 54. Foreign key definitions
SELECT k.TABLE_NAME AS child_table, k.COLUMN_NAME AS foreign_key_column,
    k.REFERENCED_TABLE_NAME AS parent_table, k.REFERENCED_COLUMN_NAME AS referenced_column,
    k.CONSTRAINT_NAME AS constraint_name
FROM information_schema.KEY_COLUMN_USAGE AS k
WHERE k.TABLE_SCHEMA = 'group15' AND k.REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY k.TABLE_NAME, k.CONSTRAINT_NAME, k.ORDINAL_POSITION;

-- 55. All relational table counts
SELECT 'Gene' AS table_name, COUNT(*) AS total_rows FROM group15.Gene
UNION ALL
SELECT 'Parameter', COUNT(*) FROM group15.Parameter
UNION ALL
SELECT 'Strain', COUNT(*) FROM group15.Strain
UNION ALL
SELECT 'Allele', COUNT(*) FROM group15.Allele
UNION ALL
SELECT 'Analysis', COUNT(*) FROM group15.Analysis
UNION ALL
SELECT 'Tissue', COUNT(*) FROM group15.Tissue
UNION ALL
SELECT 'LacZResult', COUNT(*) FROM group15.LacZResult
UNION ALL
SELECT 'PhenotypeProcedure', COUNT(*) FROM group15.PhenotypeProcedure
UNION ALL
SELECT 'ParameterDefinition', COUNT(*) FROM group15.ParameterDefinition
UNION ALL
SELECT 'ParameterDefinitionMap', COUNT(*) FROM group15.ParameterDefinitionMap
UNION ALL
SELECT 'ParameterGroup', COUNT(*) FROM group15.ParameterGroup
UNION ALL
SELECT 'ParameterGroupMember', COUNT(*) FROM group15.ParameterGroupMember
UNION ALL
SELECT 'HumanGene', COUNT(*) FROM group15.HumanGene
UNION ALL
SELECT 'Disease', COUNT(*) FROM group15.Disease
UNION ALL
SELECT 'GeneDisease', COUNT(*) FROM group15.GeneDisease
UNION ALL
SELECT 'DiseaseGenotype', COUNT(*) FROM group15.DiseaseGenotype
UNION ALL
SELECT 'HumanPhenotype', COUNT(*) FROM group15.HumanPhenotype
UNION ALL
SELECT 'PhenotypeTerm', COUNT(*) FROM group15.PhenotypeTerm
UNION ALL
SELECT 'HumanPhenotypeMember', COUNT(*) FROM group15.HumanPhenotypeMember
UNION ALL
SELECT 'EnsemblGene', COUNT(*) FROM group15.EnsemblGene
UNION ALL
SELECT 'Transcript', COUNT(*) FROM group15.Transcript
UNION ALL
SELECT 'Exon', COUNT(*) FROM group15.Exon
UNION ALL
SELECT 'TranscriptExon', COUNT(*) FROM group15.TranscriptExon
UNION ALL
SELECT 'GeneIdentifierMap', COUNT(*) FROM group15.GeneIdentifierMap
ORDER BY table_name;

-- 56. Numeric p-value range
SELECT COUNT(*) AS invalid_numeric_pvalues FROM group15.Analysis
WHERE p_value < 0 OR p_value > 1;

-- 57. Duplicate analysis files
SELECT file, COUNT(*) AS duplicate_count FROM group15.Analysis
GROUP BY file HAVING COUNT(*) > 1;

-- 58. Parameter mapping coverage
SELECT COUNT(*) AS total_parameters, COUNT(m.parameter_stable_id) AS mapped_parameters,
       COUNT(*) - COUNT(m.parameter_stable_id) AS unmapped_parameters
FROM group15.Parameter p
LEFT JOIN (SELECT DISTINCT parameter_stable_id FROM group15.ParameterDefinitionMap) m
ON p.parameter_stable_id = m.parameter_stable_id;

-- 59. MGI Ensembl mapping counts
SELECT COUNT(*) AS total_mappings, COUNT(DISTINCT gene_accession_id) AS distinct_mouse_genes,
       COUNT(DISTINCT ensembl_gene_id) AS distinct_ensembl_genes
FROM group15.GeneIdentifierMap;

-- 60. Ambiguous gene symbols
SELECT g.gene_accession_id, COUNT(DISTINCT eg.ensembl_gene_id) AS candidate_count
FROM group15.Gene g
JOIN group15.EnsemblGene eg ON CAST(g.gene_symbol AS BINARY) = CAST(eg.gene_name AS BINARY)
GROUP BY g.gene_accession_id
HAVING COUNT(DISTINCT eg.ensembl_gene_id) > 1;

-- 61. Invalid stored exon coordinates
SELECT COUNT(*) AS invalid_exon_coordinates FROM group15.Exon
WHERE exon_start > exon_end OR exon_start = 0;

-- 62. Invalid stored exon ranks
SELECT COUNT(*) AS invalid_exon_ranks FROM group15.TranscriptExon WHERE exon_rank = 0;

-- 63. Duplicate stored exon ranks
SELECT transcript_id, exon_rank, COUNT(*) AS duplicate_rank_count
FROM group15.TranscriptExon GROUP BY transcript_id, exon_rank HAVING COUNT(*) > 1;

-- 64. Ambiguous stored parameter mappings
SELECT m.parameter_stable_id, COUNT(DISTINCT m.impcParameterOrigId) AS definition_count,
       COUNT(DISTINCT pd.procedure_id) AS procedure_count
FROM group15.ParameterDefinitionMap m
JOIN group15.ParameterDefinition pd ON m.impcParameterOrigId = pd.impcParameterOrigId
GROUP BY m.parameter_stable_id
HAVING COUNT(DISTINCT m.impcParameterOrigId) > 1;

-- 65. Missing analysis files
SELECT COUNT(DISTINCT TRIM(s.file)) AS source_files_missing_from_analysis
FROM group15.staging_clean_analysis s
LEFT JOIN group15.Analysis a ON TRIM(s.file) = a.file
WHERE s.file IS NOT NULL AND TRIM(s.file) <> '' AND UPPER(TRIM(s.file)) <> 'NA' AND a.file IS NULL;

-- 66. Check stored gene mappings against source symbols
SELECT COUNT(*) AS inconsistent_gene_mappings
FROM group15.GeneIdentifierMap m
JOIN group15.Gene g ON g.gene_accession_id = m.gene_accession_id
JOIN group15.EnsemblGene e ON e.ensembl_gene_id = m.ensembl_gene_id
WHERE g.gene_symbol IS NULL OR e.gene_name IS NULL
   OR CAST(g.gene_symbol AS BINARY) <> CAST(e.gene_name AS BINARY);

-- 67. Check for multiple MP identifiers in one source value
SELECT COUNT(*) AS rows_with_multiple_mp_ids
FROM group15.staging_bespoke_phenotype
WHERE mp_ids_raw REGEXP 'MP:[0-9]+.*MP:[0-9]+';

-- 68. Original experimental data integrity

SELECT
    COUNT(*) AS original_files,
    COUNT(DISTINCT file) AS unique_files,
    SUM(OCTET_LENGTH(raw_content)) AS total_bytes,
    SUM(
        CASE WHEN SHA2(raw_content, 256) <> sha256_checksum
        THEN 1 ELSE 0 END
    ) AS checksum_errors
FROM group15.staging_original_analysis;


-- 69. IMPC SOP specifications

SELECT
    COUNT(*) AS sop_records,
    COUNT(DISTINCT data_field) AS unique_data_fields
FROM group15.DataFieldSpecification;


-- 70. Final database structure

SELECT
    COUNT(*) AS total_tables,
    SUM(TABLE_NAME LIKE 'staging_%') AS staging_tables,
    SUM(TABLE_NAME NOT LIKE 'staging_%') AS non_staging_tables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'group15'
  AND TABLE_TYPE = 'BASE TABLE';