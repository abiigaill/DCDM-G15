-- Group 15 | Gene queries

SET SESSION group_concat_max_len = 1000000;

-- Gene information
SELECT *
FROM Gene
WHERE gene_symbol IN (
    'Rln1',
    'Adora1',
    'Itih4',
    'Col8a1',
    'Bend7'
)
ORDER BY gene_symbol;

-- Analysis counts

SELECT
    g.gene_symbol,
    g.gene_accession_id,
    COUNT(a.analysis_row_id) AS analysis_count
FROM Gene g
LEFT JOIN Analysis a
    ON g.gene_accession_id = a.gene_accession_id
WHERE g.gene_symbol IN (
    'Rln1',
    'Adora1',
    'Itih4',
    'Col8a1',
    'Bend7'
)
GROUP BY g.gene_symbol, g.gene_accession_id
ORDER BY g.gene_symbol;

-- LacZ results

SELECT
    g.gene_symbol,
    g.gene_accession_id,
    COUNT(l.analysis_row_id) AS lacz_result_count
FROM Gene g
LEFT JOIN Analysis a
    ON g.gene_accession_id = a.gene_accession_id
LEFT JOIN LacZResult l
    ON a.analysis_row_id = l.analysis_row_id
WHERE g.gene_symbol IN (
    'Rln1',
    'Adora1',
    'Itih4',
    'Col8a1',
    'Bend7'
)
GROUP BY g.gene_symbol, g.gene_accession_id
ORDER BY g.gene_symbol;

-- Disease associations

SELECT
    g.gene_symbol,
    g.gene_accession_id,

    GROUP_CONCAT(
        DISTINCT CONCAT(d.doid, ' — ', COALESCE(d.disease_name, '[name unavailable]'))
        ORDER BY d.doid
        SEPARATOR ', '
    ) AS associated_diseases,
    GROUP_CONCAT(
        DISTINCT CONCAT(COALESCE(h.human_gene_symbol, '[symbol unavailable]'),
                        ' [human gene ID ', gd.human_gene_id, ']: ', d.doid)
        ORDER BY h.human_gene_symbol, gd.human_gene_id, d.doid
        SEPARATOR ', '
    ) AS human_gene_disease_associations,

    COUNT(DISTINCT d.doid) AS disease_count

FROM Gene AS g

LEFT JOIN GeneDisease AS gd
    ON g.gene_accession_id = gd.gene_accession_id

LEFT JOIN HumanGene AS h
    ON gd.human_gene_id = h.human_gene_id

LEFT JOIN Disease AS d
    ON gd.doid = d.doid

WHERE g.gene_symbol IN (
    'Adora1',
    'Bend7',
    'Col8a1',
    'Itih4',
    'Rln1'
)

GROUP BY
    g.gene_symbol,
    g.gene_accession_id

ORDER BY g.gene_symbol;

-- Human phenotype and IMPC overlap
-- Overlap is assessed at the gene level

SELECT
    g.gene_symbol,
    g.gene_accession_id,

    GROUP_CONCAT(
        DISTINCT h.human_gene_symbol
        ORDER BY h.human_gene_symbol
        SEPARATOR ', '
    ) AS associated_human_genes,

    GROUP_CONCAT(
        DISTINCT CONCAT(COALESCE(h.human_gene_symbol, '[symbol unavailable]'),
                        ' [human gene ID ', h.human_gene_id, ']: ',
                        COALESCE(h.human_gene_name, '[name unavailable]'))
        ORDER BY h.human_gene_symbol, h.human_gene_id
        SEPARATOR ', '
    ) AS human_gene_details,

    GROUP_CONCAT(
        DISTINCT CONCAT(
            COALESCE(h.human_gene_symbol, '[symbol unavailable]'),
            ' [human gene ID ', h.human_gene_id, ']: ', hpm.phenotype_id
        )
        ORDER BY h.human_gene_symbol, hpm.phenotype_id
        SEPARATOR ', '
    ) AS human_phenotype_associations,

    COUNT(DISTINCT hpm.phenotype_id) AS phenotype_count,

    MAX(hp.impc_overlap) AS impc_overlap

FROM Gene AS g

LEFT JOIN HumanPhenotype AS hp
    ON g.gene_accession_id = hp.gene_accession_id

LEFT JOIN HumanGene AS h
    ON hp.human_gene_id = h.human_gene_id

LEFT JOIN HumanPhenotypeMember AS hpm
    ON hp.human_gene_id = hpm.human_gene_id
    AND hp.gene_accession_id = hpm.gene_accession_id

WHERE g.gene_symbol IN (
    'Adora1',
    'Bend7',
    'Col8a1',
    'Itih4',
    'Rln1'
)

GROUP BY
    g.gene_symbol,
    g.gene_accession_id

ORDER BY g.gene_symbol;

-- Transcripts and exons

SELECT
    g.gene_symbol,
    g.gene_accession_id,
    eg.ensembl_gene_id,
    eg.chromosome,

    GROUP_CONCAT(
        DISTINCT t.transcript_id
        ORDER BY t.transcript_id
        SEPARATOR ', '
    ) AS transcript_ids,

    GROUP_CONCAT(
        DISTINCT CONCAT(
            t.transcript_id, ': ', te.exon_id,
            ' (rank ', te.exon_rank, ')'
        )
        ORDER BY t.transcript_id, te.exon_rank
        SEPARATOR ', '
    ) AS transcript_exon_associations,

    COUNT(DISTINCT t.transcript_id) AS transcript_count,
    COUNT(DISTINCT te.exon_id) AS exon_count

FROM Gene AS g

LEFT JOIN GeneIdentifierMap AS gm
    ON g.gene_accession_id = gm.gene_accession_id

LEFT JOIN EnsemblGene AS eg
    ON gm.ensembl_gene_id = eg.ensembl_gene_id

LEFT JOIN Transcript AS t
    ON eg.ensembl_gene_id = t.ensembl_gene_id

LEFT JOIN TranscriptExon AS te
    ON t.transcript_id = te.transcript_id

WHERE g.gene_symbol IN (
    'Adora1',
    'Bend7',
    'Col8a1',
    'Itih4',
    'Rln1'
)

GROUP BY
    g.gene_symbol,
    g.gene_accession_id,
    eg.ensembl_gene_id,
    eg.chromosome

ORDER BY g.gene_symbol;

-- Experimental results
-- PREFIX_AND_NAME mappings are unvalidated candidates

SELECT
    g.gene_symbol,
    g.gene_accession_id,
    a.analysis_row_id,
    a.analysis_id,
    al.allele_symbol,
    a.strain_name,
    a.mouse_life_stage,
    a.parameter_stable_id,
    p.parameter_name,

    GROUP_CONCAT(
        DISTINCT pg.group_name
        ORDER BY pg.group_name
        SEPARATOR ', '
    ) AS parameter_groups,

    a.p_value,
    a.status,

    GROUP_CONCAT(
        DISTINCT pp.procedure_name
        ORDER BY pp.procedure_name
        SEPARATOR ', '
    ) AS procedures,

    GROUP_CONCAT(
        DISTINCT CONCAT(
            pm.impcParameterOrigId,
            ': ',
            COALESCE(pp.procedure_name, 'Unknown procedure'),
            ' (', pm.mapping_method, ')'
        )
        ORDER BY pm.impcParameterOrigId
        SEPARATOR ', '
    ) AS procedure_mappings

FROM Analysis AS a

JOIN Gene AS g
    ON a.gene_accession_id = g.gene_accession_id

LEFT JOIN Allele AS al
    ON a.allele_id = al.allele_id

LEFT JOIN Parameter AS p
    ON a.parameter_stable_id = p.parameter_stable_id

LEFT JOIN ParameterGroupMember AS pgm
    ON p.parameter_stable_id = pgm.parameter_stable_id

LEFT JOIN ParameterGroup AS pg
    ON pgm.group_id = pg.group_id

LEFT JOIN ParameterDefinitionMap AS pm
    ON p.parameter_stable_id = pm.parameter_stable_id

LEFT JOIN ParameterDefinition AS pd
    ON pm.impcParameterOrigId = pd.impcParameterOrigId

LEFT JOIN PhenotypeProcedure AS pp
    ON pd.procedure_id = pp.procedure_id

WHERE g.gene_symbol IN (
    'Adora1',
    'Bend7',
    'Col8a1',
    'Itih4',
    'Rln1'
)

GROUP BY
    g.gene_symbol,
    g.gene_accession_id,
    a.analysis_row_id,
    a.analysis_id,
    al.allele_symbol,
    a.strain_name,
    a.mouse_life_stage,
    a.parameter_stable_id,
    p.parameter_name,
    a.p_value,
    a.status

ORDER BY g.gene_symbol, a.analysis_row_id;
