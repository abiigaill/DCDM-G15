library(shiny)
library(plotly)
library(dplyr)
library(DT)
library(stringr)
library(htmlwidgets)
library(pheatmap)

# Shared data
path <- 'clean_dataDF.csv'
raw <- read.csv(path, stringsAsFactors = FALSE)
d <- raw %>%
  mutate(p_value = suppressWarnings(as.numeric(p_value))) %>%
  filter(is.finite(p_value), p_value >= 0, p_value <= 1,
         !is.na(gene_symbol), gene_symbol != '', !is.na(parameter_stable_id)) %>%
  ungroup() %>%
  mutate(row_id = row_number(),
         procedure = coalesce(str_extract(parameter_stable_id, '^[^_]+_[^_]+'), 'Unclassified'),
         phenotype = paste(parameter_name, parameter_stable_id, sep = ' | '),
         knockout_mouse = paste(gene_symbol, allele_symbol, strain_name, sep = ' | '),
         score = -log10(ifelse(p_value > 0, p_value, NA_real_)),
         jitter_x = ((row_id * 37) %% 101 / 100 - .5) * .36)
stopifnot(nrow(d) > 0)
genes <- sort(unique(d$gene_symbol))
default_gene <- if ('Prkab2' %in% genes) 'Prkab2' else genes[1]
ph <- d %>% filter(is.finite(score), !is.na(parameter_name), parameter_name != '') %>%
  distinct(procedure, phenotype) %>% arrange(procedure, phenotype)
stopifnot(nrow(ph) > 0)
ph_groups <- split(ph$phenotype, ph$procedure)
choices_all <- function(x) c('All', sort(unique(x[!is.na(x) & x != ''])))
threshold_input <- function(id) selectInput(id, 'Significance threshold (p <=)',
  c('0.05','0.01','0.001','0.0001'), selected = '0.05')
results_ui <- function(prefix, heading) tagList(hr(), fluidRow(column(8,h4(heading)),
  column(4,actionButton(paste0(prefix,'_clear'),'Clear Selection',width='100%'))),
  textOutput(paste0(prefix,'_info')), br(), DTOutput(paste0(prefix,'_table')))


# Visualisation 3: isolated data and Shiny module
cluster_module <- local({
a <- raw %>% mutate(gene_symbol=trimws(gene_symbol), p_value=suppressWarnings(as.numeric(p_value))) %>%
  filter(!is.na(gene_symbol), gene_symbol!='', !is.na(parameter_stable_id), parameter_stable_id!='', is.finite(p_value), p_value>=0, p_value<=1) %>%
  mutate(phenotype=paste(parameter_stable_id, parameter_name, sep=' | ')) %>%
  group_by(gene_symbol, phenotype) %>% summarise(p=median(p_value), .groups='drop')
genes <- sort(unique(a$gene_symbol)); phenotypes <- sort(unique(a$phenotype))
m <- matrix(NA_real_, length(genes), length(phenotypes), dimnames=list(genes,phenotypes))
m[cbind(match(a$gene_symbol,genes),match(a$phenotype,phenotypes))] <- a$p
# Choose initial genes sharing the two most widely co-observed parameters.
obs <- 1.0 * is.finite(m)
co <- crossprod(obs); diag(co) <- 0
ij <- arrayInd(which.max(co), dim(co))
initial <- if(max(co)>=2) head(genes[obs[,ij[1]]>0 & obs[,ij[2]]>0],10) else head(genes,10)
rm(obs,co)

cluster <- function(b) {
  n <- nrow(b)
  if(n<2) return(NULL)
  o <- 1.0 * is.finite(b); b[!is.finite(b)] <- 0
  shared <- tcrossprod(o)
  s <- tcrossprod(b^2,o)
  d <- sqrt(pmax(s+t(s)-2*tcrossprod(b),0)/pmax(shared,1))
  d[shared<2] <- 1.05
  diag(d) <- 0
  hclust(as.dist(d),method='average')
}
cluster_palette <- c('Cluster 1'='#1B9E77', 'Cluster 2'='#7570B3',
  'Cluster 3'='#D95F02', 'Cluster 4'='#1F78B4', 'Unassigned'='#BDBDBD')

cluster_ui <- function(id) {
  ns <- NS(id)
  tabPanel('Clusters', h3('Gene Clustering Based on Phenotype P-values'),
  sidebarLayout(sidebarPanel(width=3,
                             selectizeInput(
                               ns('genes'),
                               'Gene symbols',
                               choices = NULL,
                               multiple = TRUE,
                               options = list(
                                 plugins = list('remove_button'),
                                 maxOptions = 10000,
                                 placeholder = 'Search and select genes...'
                               )
                             ),
    actionButton(ns('reset'),'Reset to initial genes'), textOutput(ns('count')),
    hr(), tags$strong('Gene clusters'),
    lapply(names(cluster_palette), function(label) {
      tags$div(style='display:flex;align-items:center;gap:8px;margin:8px 0;',
        tags$span(style=paste0('display:inline-block;width:14px;height:14px;flex-shrink:0;background:',cluster_palette[[label]],';')),
        tags$span(label))
    })),
    mainPanel(width=9,textOutput(ns('summary')),plotOutput(ns('heat'),height='850px'))))
}
cluster_server <- function(id) {
 moduleServer(id, function(input,output,session) {
  updateSelectizeInput(session,'genes',choices=genes,selected=initial,server=TRUE)
  observeEvent(input$reset,updateSelectizeInput(session,'genes',choices=genes,selected=initial,server=TRUE))
  output$count <- renderText(paste(length(input$genes),'of',length(genes),'genes selected'))
  result <- reactive({
    validate(need(length(input$genes)>0,'Select at least one gene.'))
    b <- m[input$genes,,drop=FALSE]
    b <- b[,colSums(is.finite(b))>0,drop=FALSE]
    validate(need(ncol(b)>0,'No valid scores.'))
    g <- cluster(b); p <- cluster(t(b))
    # A gene without any comparable neighbour is unassigned.
    shared <- tcrossprod(1.0*is.finite(b)); diag(shared)<-0
    membership <- setNames(rep('Unassigned',nrow(b)),rownames(b))
    if(!is.null(g)) {
      groups <- cutree(g,k=min(4,nrow(b)))
      for(k in unique(groups)) {
        ix <- which(groups==k)
        ok <- rowSums(shared[ix,ix,drop=FALSE]>=2)>0
        membership[ix[ok]] <- paste('Cluster',k)
      }
    }
    list(b=b,g=g,p=p,membership=membership)
  })
  output$summary <- renderText({r<-result();paste(nrow(r$b),'genes |',ncol(r$b),'phenotypes |',sum(is.finite(r$b)),'valid scores | white = missing')})
  output$heat <- renderPlot({
    r <- result(); z <- t(r$b)
    ann <- data.frame(Cluster=factor(r$membership,levels=names(cluster_palette)),row.names=names(r$membership))
    labels <- if(length(z)<=600) matrix(ifelse(is.na(z),'',formatC(z,digits=3,format='fg')),nrow(z),ncol(z)) else FALSE
    ph <- pheatmap(z,cluster_rows=if(is.null(r$p)) FALSE else r$p,
      cluster_cols=if(is.null(r$g)) FALSE else r$g,
      annotation_col=ann,annotation_colors=list(Cluster=cluster_palette),
      annotation_legend=FALSE,
      color=colorRampPalette(c('#2166AC','#92C5DE','#FFFFBF','#FDAE61','#D73027'))(100),
      breaks=seq(0,1,length.out=101),na_col='white',border_color=NA,
      display_numbers=labels,fontsize_number=8,fontsize_row=8,fontsize_col=9,
      labels_row=sub(' \\| .*','',rownames(z)),show_rownames=nrow(z)<=80,show_colnames=ncol(z)<=80,
      angle_col='45',silent=TRUE)
    # Move phenotype labels from the right to the left of the heatmap.
    gt <- ph$gtable
    ix <- which(gt$layout$name=='row_names')
    if(length(ix)==1L) {
      old <- gt$layout$l[ix]
      gt$widths[2] <- gt$widths[old]
      gt$widths[old] <- grid::unit(0,'bigpts')
      gt$layout$l[ix] <- gt$layout$r[ix] <- 2L
      gt$grobs[[ix]]$x <- grid::unit(1,'npc')-grid::unit(3,'bigpts')
      gt$grobs[[ix]]$hjust <- 1
      gt$grobs[[ix]]$just <- 'right'
    }
    grid::grid.newpage(); grid::grid.draw(gt)
  },res=96)
}
)
}
list(ui=cluster_ui, server=cluster_server)
})

# Interface
ui <- navbarPage('IMPC Phenotype Explorer',
  header = tags$head(tags$style(HTML('
    .well {background:#f5f5f5;border:1px solid #ddd;border-radius:6px;}
    .summary-box,.gene-count-panel {background:white;border:1px solid #ddd;border-radius:6px;padding:12px;margin-top:15px;}
    .gene-count {font-size:30px;font-weight:bold;color:#1565C0;text-align:center;}
    .plot-scroll {max-height:750px;overflow-y:auto;overflow-x:hidden;}
  '))),
  tabPanel('Gene', sidebarLayout(
    sidebarPanel(width=3,
                 selectizeInput(
                   'g_gene',
                   'Knockout gene',
                   choices = NULL,
                   options = list(
                     maxOptions = 10000,
                     placeholder = 'Search gene symbol...'
                   )
                 ),
      threshold_input('g_threshold'),
      selectInput('g_allele','Allele','All'),
      selectInput('g_strain','Strain','All'),
      selectInput('g_stage','Life stage','All'),
      selectizeInput('g_procedure','Procedure','All'),
      checkboxInput('g_sig_only','Show significant tests only',FALSE),
      actionButton('g_reset','Reset Filters',width='100%'),
      div(class='summary-box',h4('Summary'),verbatimTextOutput('g_summary'))),
    mainPanel(width=9,plotlyOutput('g_plot',height='600px'),results_ui('g','Phenotype tests')))),
  tabPanel('Phenotype', sidebarLayout(
    sidebarPanel(width=3,
      selectizeInput('p_phenotype','Phenotype parameter',choices=NULL,
        options=list(placeholder='Search phenotype or parameter ID...',maxOptions=3000)),
      threshold_input('p_threshold'),
      div(class='gene-count-panel',h4('Number of genes'),
        div(class='gene-count',textOutput('p_count')),
        uiOutput('p_slider'),textOutput('p_available'))),
    mainPanel(width=9,textOutput('p_display'),br(),
      div(class='plot-scroll',uiOutput('p_container')),
      results_ui('p','Knockout mouse results')))),
  cluster_module$ui('clusters'))

# Shared plotting and table helpers 
classify <- function(x,t) x %>% filter(is.finite(score)) %>%
  mutate(significance=ifelse(p_value <= t,'Significant','Not significant'))
hover <- function(x) paste0('Gene: ',x$gene_symbol,'<br>Allele: ',x$allele_symbol,
  '<br>Strain: ',x$strain_name,'<br>Life stage: ',x$mouse_life_stage,
  '<br>Procedure: ',x$procedure,'<br>Parameter: ',x$parameter_name,
  '<br>Parameter ID: ',x$parameter_stable_id,'<br>P-value: ',format(x$p_value,scientific=TRUE,digits=4),
  '<br>-log10(p): ',round(x$score,3),'<br>',x$significance)
blue_scale <- list(list(0,'#D6EAF8'),
                   list(.25,'#90CAF9'),
                   list(.5,'#42A5F5'),
                   list(.75,'#1565C0'),
                   list(1,'#082567'))
add_points <- function(p,x,t) {
  for (sig in c(FALSE,TRUE)) {
    a <- x[(x$significance=='Significant') == sig,,drop=FALSE]
    if (!nrow(a)) next
    marker <- if (sig) list(
      size = 9,
      color = as.list(as.numeric(a$p_value)),
      colorscale = blue_scale,
      cmin = 0,
      cmax = t,
      cauto = FALSE,
      showscale=TRUE,colorbar=list(title='P-value',thickness=16,len=.65),
      line=list(color='#7299B8',width=.7)) 
    else list(size=7,color='#BDBDBD',opacity=.8)
    p <- add_trace(p,data=a,x=~px,y=~py,customdata=~row_id,text=~hover_text,
      type='scatter',mode='markers',hoverinfo='text',marker=marker,
      name=if(sig) 'Significant' else 'Not significant',inherit=FALSE)
  }
  p
}
# Browser-side selection: no startup calls to event_data().
attach_selection <- function(p,id) htmlwidgets::onRender(p,"
function(el,x,data) {
  if(el._sel && el.removeListener) el.removeListener('plotly_selected',el._sel);
  if(el._desel && el.removeListener) el.removeListener('plotly_deselect',el._desel);
  el._sel=function(e){
    var ids=(e && e.points ? e.points : []).filter(function(pt){return pt.customdata != null;}).map(function(pt){return Number(pt.customdata);});
    Shiny.setInputValue(data.id,ids,{priority:'event'});
  };
  el._desel=function(){Shiny.setInputValue(data.id,[],{priority:'event'});};
  el.on('plotly_selected',el._sel);el.on('plotly_deselect',el._desel);
}",data=list(id=id))
finish_plot <- function(p,id) attach_selection(config(p,scrollZoom=TRUE,displayModeBar=TRUE,displaylogo=FALSE),id)
make_table <- function(x) {
  x <- x %>% arrange(p_value) %>% select(gene_symbol,allele_symbol,strain_name,
    parameter_name,parameter_stable_id,procedure,p_value,score,significance,mouse_life_stage)
  datatable(x,filter='top',rownames=FALSE,options=list(pageLength=10,scrollX=TRUE,
    lengthMenu=c(10,25,50,100))) %>% formatSignif('p_value',4) %>% formatRound('score',3) %>%
    formatStyle('significance',color=styleEqual(c('Significant','Not significant'),c('#1565C0','#777777')))
}

server <- function(input,output,session) {
  cluster_module$server('clusters')
  updateSelectizeInput(session,'g_gene',choices=genes,selected=default_gene,server=TRUE)
  updateSelectizeInput(session,'p_phenotype',choices=ph_groups,selected=ph$phenotype[1],server=TRUE)

  # Visualisation 1 
  g_base <- reactive({req(input$g_gene); filter(d,gene_symbol==input$g_gene)})
  observeEvent(input$g_gene,{
    a <- g_base()
    updateSelectInput(session,'g_allele',choices=choices_all(a$allele_symbol),selected='All')
    updateSelectInput(session,'g_strain',choices=choices_all(a$strain_name),selected='All')
    updateSelectInput(session,'g_stage',choices=choices_all(a$mouse_life_stage),selected='All')
    updateSelectizeInput(session,'g_procedure',choices=choices_all(a$procedure),selected='All',server=TRUE)
  })
  g_filtered <- reactive({
    a <- g_base()
    for (pair in list(c('g_allele','allele_symbol'),c('g_strain','strain_name'),c('g_stage','mouse_life_stage'),c('g_procedure','procedure'))) {
      v <- input[[pair[1]]]
      if (!is.null(v) && nzchar(v) && v!='All') a <- a[!is.na(a[[pair[2]]]) & a[[pair[2]]]==v,,drop=FALSE]
    }
    a
  })
  g_analysis <- reactive(classify(g_filtered(),as.numeric(input$g_threshold)))
  g_data <- reactive({a <- g_analysis(); if(isTRUE(input$g_sig_only)) a <- filter(a,significance=='Significant'); a})
  output$g_summary <- renderPrint({
    a <- g_analysis(); s <- sum(a$significance=='Significant')
    cat('Gene:',input$g_gene,'\nTotal tests:',nrow(a),'\nProcedures:',n_distinct(a$procedure),
      '\nUnique parameters:',n_distinct(a$parameter_stable_id),'\nSignificant tests:',s,
      '\nNon-significant:',nrow(a)-s,'\nSignificant rate:',if(nrow(a)) round(100*s/nrow(a),2) else 0,
      '%\nZero p-values excluded:',sum(g_filtered()$p_value==0),'\n')
  })
  g_keys <- reactiveVal(NULL); g_redraw <- reactiveVal(0)
  output$g_plot <- renderPlotly({
    g_redraw(); a <- g_data(); validate(need(nrow(a)>0,'No valid phenotype tests available.'))
    t <- as.numeric(input$g_threshold); cut <- -log10(t); all <- g_analysis()
    ord <- sort(unique(all$procedure)); a$px <- match(a$procedure,ord)+a$jitter_x; a$py <- a$score; a$hover_text <- hover(a)
    p <- add_points(plot_ly(source='manhattan'),a,t)
    p <- layout(p,title=list(text=paste0(input$g_gene,': ',nrow(all),' tests, ',sum(all$significance=='Significant'),' significant'),x=.02),
      dragmode='select',hovermode='closest',legend=list(orientation='h',y=1.08),
      xaxis=list(title='Procedure',tickmode='array',tickvals=seq_along(ord),ticktext=ord,tickangle=-45,range=c(.5,length(ord)+.5),automargin=TRUE),
      yaxis=list(title='-log10(p-value)',range=c(0,max(a$score,cut)*1.12)),
      shapes=list(list(type='line',xref='paper',x0=0,x1=1,yref='y',y0=cut,y1=cut,line=list(color='black',dash='dash'))),
      annotations=list(list(xref='paper',x=1,yref='y',y=cut,text=paste('p =',t),showarrow=FALSE,yanchor='bottom',xanchor='right')),
      margin=list(l=70,r=100,t=100,b=130),plot_bgcolor='white',paper_bgcolor='white')
    finish_plot(p,'g_selected')
  })
  observeEvent(input$g_reset,{
    updateSelectizeInput(session,'g_gene',selected=default_gene)
    updateSelectInput(session,'g_threshold',selected='0.05')
    for(id in c('g_allele','g_strain','g_stage')) updateSelectInput(session,id,selected='All')
    updateSelectizeInput(session,'g_procedure',selected='All')
    updateCheckboxInput(session,'g_sig_only',value=FALSE)
    g_keys(NULL); g_redraw(g_redraw()+1)
  })

  # Visualisation 2 
  p_base <- reactive({req(input$p_phenotype); filter(d,phenotype==input$p_phenotype)})
  p_analysis <- reactive(classify(p_base(),as.numeric(input$p_threshold)))
  ranking <- reactive({p_base() %>% filter(is.finite(score)) %>% group_by(gene_symbol) %>%
    summarise(min_p=min(p_value),.groups='drop') %>% arrange(min_p,gene_symbol)})
  output$p_slider <- renderUI({
    n <- nrow(ranking()); if(n<=10) return(tags$p('All available genes displayed.'))
    sliderInput('p_number',NULL,min=10,max=n,value=10,step=1,sep='')
  })
  selected_genes <- reactive({
    n <- nrow(ranking()); k <- if(n<=10) n else if(is.null(input$p_number)) 10 else min(n,max(10,input$p_number))
    head(ranking()$gene_symbol,k)
  })
  p_data <- reactive(filter(p_analysis(),gene_symbol %in% selected_genes()))
  mouse_order <- reactive({p_data() %>% group_by(knockout_mouse,gene_symbol) %>%
    summarise(min_p=min(p_value),.groups='drop') %>% mutate(rank=match(gene_symbol,selected_genes())) %>%
    arrange(rank,min_p,knockout_mouse)})
  output$p_count <- renderText(length(selected_genes()))
  output$p_available <- renderText(paste('Available genes:',nrow(ranking())))
  output$p_display <- renderText(paste0('Displaying ',length(selected_genes()),' of ',nrow(ranking()),
    ' genes | ',nrow(mouse_order()),' genotypes | ',sum(p_analysis()$significance=='Significant'),
    ' significant tests in total | ',sum(p_base()$p_value==0),' zero p-values excluded'))
  output$p_container <- renderUI(plotlyOutput('p_plot',height=paste0(max(500,28*nrow(mouse_order())+150),'px')))
  p_keys <- reactiveVal(NULL); p_redraw <- reactiveVal(0)
  output$p_plot <- renderPlotly({
    p_redraw(); a <- p_data(); validate(need(nrow(a)>0,'No valid phenotype results available.'))
    t <- as.numeric(input$p_threshold); cut <- -log10(t); ord <- mouse_order()
    a <- a %>% arrange(row_id) %>% mutate(pos=match(knockout_mouse,ord$knockout_mouse)) %>%
      group_by(knockout_mouse) %>% mutate(py=pos+if(n()>1) seq(-.18,.18,length.out=n()) else 0) %>% ungroup()
    a$px <- a$score; a$hover_text <- hover(a)
    p <- plot_ly(source='lollipop')
    for(sig in c(FALSE,TRUE)) {
      b <- a[(a$significance=='Significant')==sig,,drop=FALSE]
      if(nrow(b)) p <- add_segments(p,data=b,x=0,xend=~px,y=~py,yend=~py,
        line=list(color=if(sig) '#90CAF9' else '#BDBDBD',width=2),hoverinfo='skip',showlegend=FALSE,inherit=FALSE)
    }
    p <- add_points(p,a,t)
    labels <- ord %>% group_by(gene_symbol) %>% mutate(label=ifelse(n()==1,gene_symbol,knockout_mouse)) %>% ungroup()
    p <- layout(p,title=list(text=paste0(a$parameter_name[1],'<br><sup>',a$parameter_stable_id[1],' | ',length(selected_genes()),' genes displayed</sup>'),x=.02),
      dragmode='select',hovermode='closest',legend=list(orientation='h',y=1.08),
      xaxis=list(title='-log10(p-value)',range=c(0,max(a$score,cut)*1.12)),
      yaxis=list(title='Knockout genotype',tickmode='array',tickvals=seq_len(nrow(ord)),ticktext=labels$label,range=c(nrow(ord)+.5,.5),automargin=TRUE,showgrid=FALSE),
      shapes=list(list(type='line',xref='x',x0=cut,x1=cut,yref='paper',y0=0,y1=1,line=list(color='black',dash='dash'))),
      annotations=list(list(xref='x',x=cut,yref='paper',y=1,text=paste('p =',t),showarrow=FALSE,yanchor='bottom')),
      margin=list(l=130,r=100,t=110,b=60),plot_bgcolor='white',paper_bgcolor='white')
    finish_plot(p,'p_selected')
  })

  # Independent selection and tables
  observeEvent(input$g_selected,{k <- unlist(input$g_selected); g_keys(if(length(k)) k else NULL)},ignoreNULL=FALSE)
  observeEvent(input$p_selected,{k <- unlist(input$p_selected); p_keys(if(length(k)) k else NULL)},ignoreNULL=FALSE)
  observeEvent(g_data(),g_keys(NULL),ignoreInit=TRUE)
  observeEvent(p_data(),p_keys(NULL),ignoreInit=TRUE)
  observeEvent(input$g_clear,{g_keys(NULL);g_redraw(g_redraw()+1)})
  observeEvent(input$p_clear,{p_keys(NULL);p_redraw(p_redraw()+1)})
  g_table_data <- reactive({a <- g_data(); k <- g_keys(); if(!is.null(k)) a <- filter(a,row_id %in% k); a})
  p_table_data <- reactive({a <- p_data(); k <- p_keys(); if(!is.null(k)) a <- filter(a,row_id %in% k); a})
  output$g_info <- renderText(paste('Showing',nrow(g_table_data()),'phenotype tests.'))
  output$p_info <- renderText(paste('Showing',nrow(p_table_data()),'phenotype test records.'))
  output$g_table <- renderDT(make_table(g_table_data()),server=TRUE)
  output$p_table <- renderDT(make_table(p_table_data()),server=TRUE)
}
shinyApp(ui,server)

