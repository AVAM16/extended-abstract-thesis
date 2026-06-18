#import "@preview/charged-ieee:0.1.4": ieee
#import "@preview/zero:0.6.1": num, set-group, set-num, set-round

#show raw: set text(size: 7.5pt)

#set-group(
  size: 3,
  separator: sym.space.thin,
)

#set-num(math: false)

#set-round(mode: "places", precision: 3, pad: false)

#show: ieee.with(
  title: [InteropPatterns: Data-Driven Analysis of Cross-Chain Transactions and Protocols],
  abstract: [
    Decentralized finance (DeFi) has pushed the rapid proliferation of heterogeneous blockchain networks, requiring cross-chain communication protocols to bridge assets and state. However, the lack of standardization and granularity in existing cross-chain metrics makes tracking network behaviors, transaction flows, and security threats highly challenging. This paper presents InteropPatterns, a framework to ingest, model, and analyze cross-chain transaction (cctx) patterns using a data-driven graph approach. Bypassing proprietary APIs and data aggregators, InteropPatterns utilizes direct node access to ingest cctxs.
    We map this multi-chain transaction network into a graph database that fits this purpose. Utilizing unsupervised graph techniques (including Strongly and Weakly Connected Components and personalized PageRank conductance sweeps), we systematically detect fraud or inflating communities. Using path expansion, among other graph techniques, we evaluate potential security anomalies, find and isolate clusters of Sybil activity, wash trading cycles, smurfing structures, and fast drainer phishing schemes. Modeling the data into a graph database also allowed an efficient analysis of fee structures and usage patterns across bridges and blockchains.
    To test the effectiveness of our approach, we ingested over 11.28 million matched cross-chain transactions representing 28.20 billion USD in volume across four bridges and eleven blockchains. Our heuristics identified 221 multi-hop mixing paths, #num[34655] strongly connected components, 792 Fan-in Sybil clusters, #num[10775] Fan-out Sybil clusters, 3 unique wash trading cycles, 100 smurfing clusters, and 720 fast drainage patterns.
  ],
  // authors: (
  //   (
  //     name: "Artur Martins",
  //     department: [INESC-ID],
  //     organization: [Instituto Superior Técnico],
  //     location: [Lisbon, Portugal],
  //     email: "artur.martins@tecnico.ulisboa.pt",
  //   ),
  //   (
  //     name: "André Augusto",
  //     department: [INESC-ID],
  //     organization: [Instituto Superior Técnico],
  //     location: [Lisbon, Portugal],
  //     email: "andre.augusto@tecnico.ulisboa.pt",
  //   ),
  //   (
  //     name: "André Vasconcelos",
  //     department: [INESC-ID],
  //     organization: [Instituto Superior Técnico],
  //     location: [Lisbon, Portugal],
  //     email: "andre.vasconcelos@tecnico.ulisboa.pt",
  //   ),
  //   (
  //     name: "Miguel Correia",
  //     department: [INESC-ID],
  //     organization: [Instituto Superior Técnico],
  //     location: [Lisbon, Portugal],
  //     email: "miguel.p.correia@tecnico.ulisboa.pt",
  //   ),
  // ),
  index-terms: ("Blockchain", "Interoperability", "Cross-Chain Communication"),
  bibliography: bibliography("refs.bib"),
)

= Introduction
Blockchain networks traditionally operate as isolated silos, lacking built-in mechanisms for cross-chain communication @Li:2023. As the decentralized ecosystem proliferated, interoperability mechanisms (bridges, relays, and cross-chain message-passing networks) became vital to bridge assets and state across distinct networks @Wei:2022. Early conceived mechanisms, such as Ripple's Interledger Protocol (ILP) in 2012 @vanGlabbeek2023 and early notary frameworks @Haugum:2022, set the foundation for contemporary protocols. Vitalik Buterin's landmark 2016 work, _Chain Interoperability_, formalized the structure and needs of these solutions @Wei:2022. However, cross-chain communication has introduced severe systemic risks, with security incidents inflicting over _3 billion USD_ in cumulative losses as of 2024 @Rafael:2024.

Beyond serious security breaches, public blockchain metrics are heavily distorted. Popular ecosystem aggregators fail to provide granular, real-time tracking, and published numbers like Total Value Locked (TVL) are frequently inflated by double-counting or multi-hop synthetic transaction rings @Saggese:2025.

Cross-chain bridges are solutions that enable interoperability between heterogeneous blockchains. In contrast to the underlying blockchains, the bridges often provide inferior security guarantees @Jakob:2024.

This paper introduces InteropPatterns, a data engineering and graph analytics solution focused on extracting actionable intelligence directly from raw blockchain events. We investigate how to systematically ingest multi-chain data without third-party dependencies, model heterogeneous flows, and deploy unsupervised graph techniques to surface malicious behaviors.

To address these challenges, InteropPatterns deploys unsupervised graph techniques to systematically detect fraudulent or volume-inflating communities. Specifically, we leverage path expansion algorithms to evaluate security anomalies and isolate coordinated behaviors, such as clusters of Sybil activity, wash trading cycles, multi-hop smurfing structures, and fast-draining phishing schemes. Furthermore, representing the data within a graph environment enables high-performance path queries to analyze economic fee structures and transaction routes across distinct bridges and networks.

We ingested over _11.28_ million matched cross-chain transactions representing _28.20 billion USD_ in volume across _four_ (one bridge was discarded due to batching issues) bridges and _eleven_ blockchains. Our heuristics identified _221_ multi-hop mixing paths, _#num[34655]_ strongly connected components, _792_ Fan-in Sybil clusters, _#num[10775]_ Fan-out Sybil clusters, _3_ unique wash trading cycles, _100_ smurfing clusters, and _720_ fast drainage patterns. The findings reveal the existence of multiple attack vectors that leverage cross-chain protocols for obfuscation and illicit fund movement, highlighting the critical need for enhanced monitoring and security measures in the rapidly evolving multi-chain ecosystem.

The usage and fee analysis also revealed significant heterogeneity across protocols, with Across having the lowest average sum of source and destination fee, and CCTP showing a much higher average destination fee than source fee. CCTP also carries an unusually high total USD volume, indicating that it is used for larger transfers than the other protocols.

The main contributions of this paper are:
- A data collection architecture that bypasses third-party APIs and directly queries blockchain nodes, ensuring complete data integrity and granularity.
- We model the cross-chain transaction network as a graph database, enabling efficient querying and analysis of complex relationships between transactions, addresses, and chains.
- We apply unsupervised graph techniques to detect various types of malicious behaviors, including cross-chain mixing, synthetic volume inflation, wash trading, smurfing, and fast drainage patterns.
- We analyze fee structures and usage patterns across different bridges and chains, providing insights into the economic aspects of cross-chain transactions.

The next chapters detail the related work, data collection methodology (including graph modeling), data analysis techniques, implementation details, evaluation results, and the conclusions.

= Related Work
This section reviews and discusses the most relevant literature on cross-chain datasets and analytical tools. These studies provide valuable insights for designing the proposed InteropPatterns framework.

_XChainDataGen (XCDG)_ @Andre:2025 is a modular and extensible framework that extracts cross-chain data across 5 bridges and 11 blockchains. While XCDG enables reproducible experiments and highlights critical latency-security trade-offs, its scope is restricted to EVM-compatible networks and lacks any downstream security analytics.

_XChainWatcher_ @Andre:xchainwatcher is a pluggable monitoring framework leveraging a Datalog-based execution engine to enforce cross-chain invariant rules. Although it successfully detected Nomad and Ronin finality violations and attack patterns across an 81K transaction corpus, its rule-modeling process remains highly manual and tightly coupled to specific bridge semantics, limiting its scalability.

_CrossAAD_ @Lin:2025 implements a machine learning (supervised) approach to identify abnormal cross-chain accounts. Using a dataset of 425K transactions crawled from the now-defunct Multichain bridge, the authors engineered nineteen statistical features and utilized XGBoost classifiers. While achieving robust predictive precision, the study's generalizability is constrained by its focus on a single, deprecated protocol. Similarly, _BlockMAP_ @Cao:2025 presents a real-world corpus of 200K transactions to analyze temporal trends and circular transfers, but is entirely limited to the MAP protocol's single-bridge architecture.

_CrossAlert_ @Hu:2024 is part of the largest measurement study to date, collecting over _80 million_ transactions from 13 bridges using explorers and Go-Ethereum nodes. To detect misbehaviors, they developed _CrossAlert_, a system that integrates token inspection and transaction replaying to uncover fake tokens and unmatched transactions. Despite its scale, maintaining full simulation capabilities incurs high storage costs, and the framework relies primarily on manual labels and standard heuristics rather than graph-based topological clustering to uncover coordinated malicious behaviors.

InteropPatterns introduces a first-of-its-kind multi-bridge graph database representation, deploying unsupervised community detection and structural conductance metrics to expose coordinated malicious behaviors (such as wash trading and cross-chain mixing) without requiring costly simulation nodes or relying on static explorer labels.

It is superior to other approaches in terms of data accuracy, scalability, and the ability to detect complex, multi-hop patterns of malicious behavior. It is not effective in real-time detection due to the computational complexity of graph analytics, but it provides a powerful tool for forensic analysis and understanding the underlying structure of cross-chain transactions. Additionally, direct node access is slower than using APIs, but it provides a much more complete and accurate dataset, which is crucial for the type of analysis we are performing. Unsupervised graph techniques are more effective at detecting complex patterns of malicious behavior that may not be captured by static rules or supervised learning models, but they can also produce false positives and require careful interpretation.

= Data Collection
To guarantee data integrity and granularity, InteropPatterns bypasses proprietary APIs, centralized web explorers, and historical aggregators. These traditional data sources impose severe constraints, including rate limitations, latency and potential alterations @Shankar:2024. Instead, InteropPatterns utilizes the XChainDataGen transaction searcher to directly query blockchain nodes for raw event logs, transaction receipts, and block metadata. This approach ensures that all data is obtained from the canonical ledger, providing a complete and unfiltered view of cross-chain activity.

== Data Retrieval Methodology
The first step in the data collection process was to evaluate all data retrieval methodologies:
- _Blockchain Data Aggregators_: Platforms such as DeFiLlama and Dune Analytics provide unified queries but rely on off-chain servers, customized non-standard balance functions, or proprietary routing APIs that introduce latency and downtime @Shankar:2024. These platforms lack the event-level historical completeness required for forensic-grade anomaly tracing.
- _Bridge APIs_: Protocol-specific APIs offer convenient query layers but impose severe rate-limits, are subject to sudden schema changes, and deliver pre-curated data that may omit failed executions or silent state rollbacks.
- _Blockchain Explorers_: Standard web scrapers targeting services like Etherscan suffer from high latency, API rate-limiting, and inconsistent representations across different network explorers, rendering them unsuitable for high-throughput transactional matching.
- _Direct Node Access_: Involves connecting directly to the nodes of the blockchains involved in cctxs. This method allows for comprehensive data collection, as it provides access to all transaction data without relying on third-party services. The main drawback of this approach is the complexity of implementation and the need for significant computational resources to process and store the data.

Direct Node Access, while demanding substantial local storage and complex parsing engines, bypasses these structural vulnerabilities. It guarantees absolute access to raw event logs and transaction receipts directly from the canonical ledger.

XChainDataGen was chosen as the data collection tool because it provides a robust, low-level block-scanning foundation, allowing us to bypass the development of raw RPC parsing routines and transaction-matching logic. Instead, we focused our engineering contributions on designing the entire processing pipelines, graph modeling workflows, and analysis modules. These high-throughput normalization and graph-ingestion systems are entirely novel contributions of this work and were built from the ground up to enable our downstream graph analytics.

// The dataset used in this work was obtained from a large-scale collection run spanning June to December 2024. It covers 4 prominent protocols: Circle CCTP (V1), Chainlink CCIP, Across Protocol, and Stargate Finance (operating in Taxi mode). The Stargate Bus configuration was intentionally excluded because it utilizes batched state updates that bundle multiple independent user transfers into a single transaction, obfuscating individual user-level interactions and blocking granular matching.

// The target networks include twelve major blockchains: Ethereum, Avalanche, BNB Chain, Base, Linea, Scroll, Optimism, Arbitrum, Polygon, Ronin, and Gnosis. The raw data, delivered as PostgreSQL database dumps, was imported locally in approximately 11 minutes.

== Graph Modeling
Relational schemas struggle with deep multi-hop traversals due to expensive recursive join operations. To support high-performance path queries, the matched transactions are mapped into a graph environment. Each unique address-chain pair is modeled as a distinct node, and each cross-chain transaction (cctx) is represented as a directed edge connecting the source and destination nodes. This structure allows for efficient traversal and analysis of complex multi-hop paths. Each row of the original relational database corresponds to a single cctx and two nodes (source and destination).
// For data manipulation, the pipeline utilizes the `polars` library in Python, extracting data via the `read_database_uri` function over the novel `ADBC` (Arrow Database Connectivity) engine. ADBC completely bypasses the socket-level overhead of traditional ORMs (like SQLAlchemy) and outpaces specialized engines like `connectorx`, reducing the graph database conversion time to under five minutes.

The normalized graph database is modeled with the following schema:
- _User Nodes_: Each node represents a unique entity defined by its blockchain address and network, having the properties:
  - `address`: The on-chain address of the user.
  - `blockchain`: The specific blockchain network.
- _SENT Relationships_: Directed edges representing cctxs from a source user to a destination user, having the properties:
  - `amount_usd`: The fiat value of the transaction in USD.
  - `src_timestamp`/`dst_timestamp`: Unix timestamps on the source and destination chains.
  - `src_fee_usd`/`dst_fee_usd`: Transaction fees in USD.
  - `src_transaction_hash`/`dst_transaction_hash`: Transaction hashes.
  - `bridge`: The cross-chain bridge protocol utilized.

// The finalized graph database consists of exactly _#num[11285753]_ cctxs, transporting a total value of _28 billion USD_. Structurally, the network represents _#num[3612029]_ unique nodes linked by _#num[7759703]_ directed relationships.
// was completed in around 16 minutes (11 of those minutes were spent on importing dumps into their corresponding PostgreSQL databases)
The entire pipeline for processing dumps from a relational database, normalizing the data, and importing it into the graph database is shown in @fig:graph_normalization.

#figure(
  image("Images/IntoNeo4j.pdf", width: 60%),
  caption: [Graph Database Normalization Process],
  placement: top,
) <fig:graph_normalization>

= Data Analysis
The main contribution of this work is the application of graph analytics to cctx data. By modeling the data as a graph, we can apply various algorithms and heuristics to detect patterns of malicious behavior, analyze fee structures, and understand usage patterns across different bridges and chains.
== Cross-Chain Mixing Heuristics
Malicious entities routinely utilize multi-hop cross-chain paths to obfuscate the flow of illicit funds, separating the criminal origin from the eventual cash-out point. To systematically flag potential mixing paths without any previous labels, we implemented a precise heuristic query using path expansion techniques. The query isolates transaction paths matching the following criteria:
- _Minimum/Maximum path length_
- _Minimum number of distinct bridges_
- _Maximum time difference between sequential hops_
- _Maximum allowed variance in transaction amounts across hops (in USD)_
// - `min_hops`: 3,
// - `max_hops`: $inf$,
// - `min_distinct_bridges`: 2,
// - `max_time_diff`: #num[86400] seconds (1 day maximum constraint between sequential hops),
// - `max_amount_variation`: 1000 USD (to track value consistency across hops).

// The path traversal query exposed exactly _221 high-confidence mixing paths_ inside the dataset. The maximum path length reached _43 sequential hops_, crossing a maximum of _3 different bridges_. Analysis of these mixing vectors, shown in the heatmap in @fig:mixing_heatmap, indicates a heavy blockchain pair concentration, dominated heavily by transitions moving from Base to Arbitrum and within Arbitrum to Arbitrum loops, highlighting where obfuscation efforts concentrate.

// #figure(
//   image("Images/obfuscating_transactions_heatmap.svg"),
//   caption: [Heatmap of the distribution of potential cross-chain mixing paths by source and destination chains.],
//   placement: bottom,
// ) <fig:mixing_heatmap>

== Community Detection and Artificial TVL
To expose artificial volume inflation (synthetic transactions in a closed community executed solely to manipulate bridge usage metrics or farm incentives), we evaluated the transaction network using unsupervised community detection algorithms. Given the unsupervised approach, the choice of algorithm and its parameters is critical to the community detection performance.

=== Evaluation of Algorithms
Three distinct community detection algorithms were evaluated over the global graph topology:

- _Weakly Connected Components (WCC)_ groups nodes that are reachable from each other regardless of edge direction @Anderson:1991.
// The global sweep identified #num[163027] components. The largest component meeting our threshold filter (5000 nodes) contained #num[1339] nodes and #num[1339] edges.
- _Louvain_ is a hierarchical clustering algorithm that optimizes modularity, which measures the density of edges within communities compared to edges between communities @Lu:2015.
// It generated #num[244091] communities, where the largest sub-5,000 node community contained #num[1614] nodes and #num[7717] edges.
- _Strongly Connected Components (SCC)_ identifies subgraphs where a directed path exists between every pair of nodes @Mehlhorn:2017. Because substantial capital is rarely abandoned in transit, artificial volume loops require funds to be cycled back to the originating address or an entity under the same controller, forming closed, directed topological loops.
// SCC identified #num[34655] strongly connected components, with the largest containing 194 nodes and 337 edges.

To measure the structural isolation and evaluate whether these communities represent single-bridge loops, we calculated the Average Dominant Bridge Proportion. Let $C$ be the set of all evaluated communities, and let $T_c$ be the set of all transactions within a specific community $c in C$. Let $B_c$ represent the set of all unique bridges utilized in community $c$, and let $"bridge"(t)$ denote the bridge used by transaction $t$.

First, we calculate the proportion of transactions utilizing the most frequent bridge for a single community $c$, denoted as $P(c)$:
$
  P(c) = ( max_(b in B_c) |{ t in T_c | "bridge"(t) = b }| ) / (|T_c|)
$

Finally, we compute the average of these proportions across all detected communities obtaining the Average Dominant Bridge Proportion (ADBP) as follows:
$
  "ADBP" = 1 / (|C|) sum_(c in C) P(c)
$ <avg_dominant_bridge_proportion>

// Applying this to the top 500 communities for each algorithm revealed:
// - _SCC:_ Dominant bridge proportion of _100.0%_.
// - _WCC:_ Dominant bridge proportion of _98.238%_ (with 57 communities using at least one non-dominant bridge).
// - _Louvain:_ Dominant bridge proportion of _93.228%_ (with 194 communities using non-dominant bridges).

// These results confirm that SCC possesses the lowest false-positive rate, successfully isolating tightly bounded, single-bridge volume loops without picking organic multi-bridge routing hubs. This also shows that manipulators isolate their capital inside a single protocol to optimize yield or farm specific campaigns.

=== SCC optimization
To scientifically test the performance of community detection in isolating these artificial cctxs, we evaluated the structural isolation of candidate networks using a conductance sweep analysis @Andersen:2007. Because obfuscation rings and fraudulent networks typically limit their exposure to the broader graph, their true communities should exhibit low conductance, meaning the vast majority of their transaction volume is strictly internal. To verify this, we took the top 500 communities identified by SCC, expanded them to include their immediate 1-hop neighborhoods (to minimize computational complexity) and ranked the nodes using a Personalized PageRank @Brin:1998.

The Personalized PageRank update for a node $A$ can be expressed as:
$
  "PR"(A) = (1-d)v_A + d sum_(T in M_A) "PR"(T)/C(T)
$ <page_rank_formula>

\ Where $d$ is the damping factor, set to 0.85; $M_A$ is the set of nodes pointing to $A$, and $C(T)$ is the out-degree of node $T$. The personalization vector $v_A$ is defined as $v_A = 1 slash abs(S)$ if node $A$ belongs to our original community core $S$, and $v_A = 0$ otherwise. This ensures that the random walk constantly restarts within the suspected community, keeping the highest scores localized strictly to the relevant neighborhood.

By iteratively calculating the conductance across these clusters, we can plot a profile that reveals the optimal mathematical boundary of each suspected fraudulent community. Conductance ($Phi$) evaluates the proportion of a cluster's transaction volume that leaks outside of its boundaries. For a given set of nodes $S$, the conductance is defined as:
$
  Phi(S) = "Cut"(S) / "Vol"(S)
$ <conductance_formula>

\ Where $"Cut"(S)$ is the total weight of the edges with exactly one endpoint in $S$ and the other endpoint outside of $S$, and $"Vol"(S)$ is the total volume (sum of degrees or transaction weights) of all nodes within the set $S$. A strict obfuscation ring isolating its funds will try to minimize this ratio, yielding a low conductance close to $0$.

// SCC identified #num[34655] strongly connected components, with the largest containing 194 nodes and 337 edges. The optimal subgraphs yielded a Median Optimal Conductance of _0.208_, requiring the pruning of only _15.25_ peripheral nodes, and _417_ communities met the high-confidence modularity threshold ($Phi < 0.35$). These communities are shown in the scatter plot in @fig:conductance_scc, where the x-axis represents the number of nodes in the optimal subgraph and the y-axis represents the conductance value.

// #figure(
//   image("Images/optimal_clusters_distribution_scc.svg"),
//   caption: [Scatter plot detailing the distribution of optimal communities derived from the PageRank sweep for SCC. The red dashed line represents the high-confidence modularity threshold ($Phi$ < 0.35).],
// ) <fig:conductance_scc>

To further refine the SCC candidate set, we also performed a local seed expansion analysis around the most structurally important nodes. For each strongly connected component, we did the following:
+ Ranked nodes by a combined score of weighted degree and cumulative transaction volume
+ Expanded the top-ranked seeds to their 1-hop neighborhood
+ Recomputed the Personalized PageRank and conductance on this subgraph

// This procedure generated _3783_ seed expansions, of which _2493_ produced conductance values below the high-confidence threshold $Phi < 0.35$. The distribution of seed expansion distributed by optimal conductance is shown in @fig:seed_conductance_scc.

These low-conductance expansions identify tighter and more internally cohesive substructures than the raw SCC cores alone, and therefore provide a practical way to prioritize the most suspicious neighborhoods in an otherwise unsupervised setting. Importantly, this step should be interpreted as a candidate-ranking mechanism rather than a definitive proof of artificial activity: it highlights the SCC neighborhoods that are most structurally isolated and most likely to contain obfuscation behavior, but it does not by itself establish malicious intent.

// #figure(
//   image("Images/scc_seed_conductance_distribution.svg"),
//   caption: [Bar chart showing the distribution of conductance values for the seed expansions of the top 500 strongly connected components. The red dashed line represents the high-confidence modularity threshold ($Phi$ < 0.35).],
//   placement: bottom,
// ) <fig:seed_conductance_scc>

== Security Analytics
Given the existence of various attack vectors that leverage cross-chain protocols for obfuscation and illicit fund movement, we designed specific heuristics to detect and analyze these behaviors. The following sections detail the methodologies for detecting various malicious behaviors.

=== Sybil Node Detection
Sybil attacks involve a single entity creating an array of nodes to spoof identities or dominate network authority @Iqbal:2021. In the cross-chain context, Sybil behavior is exposed by capturing extreme Fan-in and Fan-out topological patterns. We defined the following heuristic parameters to flag potential Sybil nodes:
- _Minimum Distinct Senders/Receivers_
- _Detection Time Interval_ (grouping transactions by day/hour)

// With the minimal threshold set to 10 distinct senders and 10 distinct receivers and the temporal window set to 1 day, we identified _792_ Fan-in clusters and _10775_ Fan-out clusters. Base was a very common source and target of sybil activity, as seen in the scatter plot in @fig:fan_in_out_blockchain.

// #figure(
//   image("Images/fan_in_out_blockchain.png"),
//   caption: [Scatter plots of cluster size vs Fan-in and Fan-out financial values for potential Sybil nodes. The x-axis represents the size of the all the distinct senders/receivers for each node, and the y-axis represents the total incoming/outgoing transaction value in USD for each node.],
// ) <fig:fan_in_out_blockchain>

=== Wash Trading Cycle Detection
Wash trading is characterized by high-volume, rapid-succession transactions executed to create an illusion of liquidity or market depth @Cong:2023. We isolated wash trading networks by detecting directional transaction cycles meeting the following parameters:
- _Minimum/Maximum cycle length_
- _Minimum USD value per hop_
- _Maximum USD value loss in percentage_
- _Maximum cycle duration_

// The algorithmic sweep captured extensive cyclic structures (limited to 50 cycles due to computational constraints, yielding 3 completely unique cycles), where the average internal volume of detected wash-trading cycles was _#num[60179.02] USD_ and the average execution time was _18.361_ hours. These represent highly automated, complex, long-running cycles that move significant capital across multiple hops.

=== Smurfing Detection
Smurfing is a money laundering technique where a large sum of capital is divided into smaller, less conspicuous transactions to evade threshold-based compliance detection @Thommandru:2023. In the cctx environment, smurfing involves routing multiple transactions with uniform amounts from a single origin address to a single destination address within tight temporal windows.

We designed a method to isolate potential smurfing behavior based on four heuristic filters:
- _Minimum Number of Transactions between the same source and destination address pair_
// At least 5 transfers between the same source and destination address pair.
- _Temporal Window between the first and last transfer_
// An execution window of under 1 hour (3,600 seconds) between the first and last transfer.
- _Maximum Coefficient of Variation (CV)_
// A threshold of $"CV" <= 0.15$ on transfer amounts to filter for highly uniform values.
- _Minimum Aggregate Value (in USD)_
// A total transfer value of at least #num[10000] USD to focus on economically significant laundering.

// The heuristic sweep was limited to 100 potential smurfing patterns (capped due to computational search limits). Within the flagged structuring clusters:
// - The size of the transaction groups ranged from a minimum of 10 to a maximum of _120_ transfers, with a mean of _22.77_ transactions per cluster.
// - Financial volumes were substantial, with the largest isolated cluster moving exactly _15 million USD_. The median structuring cluster moved _#num[35669.84] USD_, while the mean stood at _#num[248963.02] USD_.
// - Structuring speed was highly rapid: the average time elapsed between the first and last transaction in a cluster was only _27.3 minutes_ (median of _26.4 minutes_).

// These metrics highlight that cross-chain smurfing is highly automated, utilizing programmatic scripts to execute dozens of uniform-value transfers within minutes across multiple blockchains.

=== Fast Drainage
A critical threat vector in Web3 involves wallet-draining phishing scripts, where compromised private keys or signatures cause an immediate asset flight. Because drainers seek to evade local network blacklists, they immediately route stolen capital across bridges to alternate networks. We tracked fast drainage patterns by filtering for a large amount of tokens being transferred from a node within a short time window.

We searched using the following heuristic parameters:
- _Minimum Aggregate Value (in USD)_
- _Minimum Transaction Count_
- _Block Time Multiplier_: We have a list of average block times for each network, and we multiply this by a multiplier to set the maximum time window between transactions.

// We found _720_ instances of fast drainage behavior, with a total moved value of _149.58_ million USD. The maximum individual transfer value was _10 million USD_, the mean was _#num[213083.79]_ and the median was _#num[71661.08] USD_. The average time between transfers was _2.65_ seconds and _637_ clusters had no time between transfers. The distribution of these patterns across destination target networks reveals a severe imbalance, visualized in @fig:fast_drainage_blockchain_stats. The premier target for potential fast drainage behavior was _Linea, containing over 600 isolated drainage instances_, followed by _Ethereum with approximately 50 patterns_. This indicates a pronounced architectural or operational preference by malicious drainer networks.

// #figure(
//   image("Images/fast_drainage_blockchain_stats.png"),
//   caption: [Bar charts showing the distribution of potential fast drainage patterns by blockchain and the total moved value in USD for each blockchain.],
// ) <fig:fast_drainage_blockchain_stats>

== Fee and Usage Analysis
Fees are an important aspect of cctxs, as they can impact the cost and efficiency of using interoperability protocols. Analyzing protocol fees can provide insights into the economic incentives for users. We analyzed the average source and destination fees for each bridge in the dataset. Outliers (transactions where $"src_fee_usd" + "dst_fee_usd" > "fee_usd"$ and `NULL` fees were treated as 0) were removed.

To further refine the analysis, we also examined the fee structures at the route level, breaking down fees by chain pair. This allowed us to identify patterns and differences in fee structures across different bridges and chains.

For usage volume, we analyzed the percentage of total transactions by chain pair for each bridge, as well as the total USD volume moved by each bridge.
// Protocol fee profiling shows clear differences across bridges. Across has the lowest average source fee and a near-symmetric source/destination fee structure, while Stargate Taxi has the lowest average destination fee. CCTP stands out with a much higher average destination fee than source fee. All the averages are shown in @avg_fees_table.

// #figure(
//   caption: [Average fee (in USD) for each bridge in the dataset. Outliers have been removed. Rounded to 3 decimal places.],
// )[
//   #set text(size: 7pt, hyphenate: false)
//   #set table(fill: (x, y) => if y == 0 { gray })
//   #table(
//     columns: 3,
//     table.header([*Bridge*], [*Avg Src Fee (USD)*], [*Avg Dst Fee (USD)*]),
//     [CCTP], num[0.7984717421998093], num[4.524504408323653],
//     [Stargate Taxi], num[0.9208073542296791], num[0.09544459715292201],
//     [CCIP], num[2.214479035941734], num[1.3843577449398234],
//     [Across], num[0.49827542708321987], num[0.504067162527289],
//   )
// ] <avg_fees_table>

// To further understand these patterns, we analyzed fee structures at the route level. When fees are broken down by chain pair as seen in @fig:avg_fee_by_chain_pair_and_bridge, CCTP shows notably high destination-side costs on Polygon, Stargate Taxi shows very high source fees for routes originating on Ethereum, and both CCIP and Across also exhibit elevated fees on Ethereum-linked routes compared to other chains. The same route-level view also indicates that CCTP supports fewer chain pairs (out of the analyzed set) than the other protocols.

// #figure(
//   image("Images/avg_fee_by_chain_pair_and_bridge.png"),
//   caption: [Average Fee (in USD) by chain pair for each bridge in the dataset. Outliers have been removed. Rounded to 2 decimal places.],
//   placement: top,
// ) <fig:avg_fee_by_chain_pair_and_bridge>

// Usage volume is similarly heterogeneous across protocols. The dataset includes #num[3864421] Across transactions, #num[3291711] Stargate Taxi transactions, #num[592141] CCTP transactions, and #num[11430] CCIP transactions, highlighting a large adoption gap between the two largest bridges and the smaller ones. In total USD moved, Stargate Taxi leads with _#num[10413349757.499273]_, followed by CCTP (_#num[8567499547.37248]_), Across (_#num[5513691572.699947]_), and CCIP (_#num[427714608.21757627]_).

// Combining count and value reveals distinct behavioral profiles: Across processes the most transfers, while CCTP carries larger average transfer sizes despite far fewer transactions. Chain-pair concentration further shows that Arbitrum$arrow.long$Base is dominant in Across and also prominent in Stargate Taxi, where Arbitrum$arrow.long$Optimism is another major corridor; CCIP is most concentrated on BNB Chain$arrow.long$Base, and CCTP is centered on Base$arrow.l.r.long$Arbitrum flows. Overall, repeated dominance of Arbitrum-Base routes across multiple bridges shows that this pair is a critical point of focus for cross-chain transactions.

= Implementation
The InteropPatterns framework is implemented in _Python_ (using `marimo` as a Jupyter Notebook alternative, `Polars` for fast data manipulation and `ADBC` for database connectivity) and _Neo4j_ (for graph database modeling and querying). Neo4j's APOC and Graph Data Science libraries are leveraged for advanced graph analytics, including community detection, path finding, and centrality measurements. For data collection, we utilize the XChainDataGen framework, built in Python.

The dataset used in this work is obtained from a large-scale collection run spanning June to December 2024. It covers 4 prominent protocols: Circle CCTP (V1), Chainlink CCIP, Across Protocol, and Stargate Finance (operating in Taxi mode). The Stargate Bus configuration is intentionally excluded because it utilizes batched state updates that bundle multiple independent user transfers into a single transaction, obfuscating individual user-level interactions and blocking granular matching.

The target networks include twelve major blockchains: Ethereum, Avalanche, BNB Chain, Base, Linea, Scroll, Optimism, Arbitrum, Polygon, Ronin, and Gnosis. The raw data, delivered as PostgreSQL database dumps, is imported locally in approximately 11 minutes. The dataset is in the form of a PostgreSQL dump, which is imported into a local PostgreSQL database using the `psql -U` command for each bridge (table).

The finalized graph database consists of _#num[11285753]_ cctxs, transporting a total value of _28 billion USD_. Structurally, the network represents _#num[3612029]_ unique nodes linked by _#num[7759703]_ directed relationships.

= Experimental Evaluation
After constructing the graph database and defining the necessary heuristics/algorithms, we conducted a series of experiments to evaluate the effectiveness of our approach in detecting cross-chain malicious behaviors. Parameters for each heuristic were defined based on domain knowledge and the results were analyzed to identify patterns and anomalies in the cross-chain transaction data.

== Cross-Chain Mixing
When searching for cross-chain mixing paths, we applied the following heuristic parameters to isolate potential obfuscation behavior:
- `min_hops`: 3,
- `max_hops`: $inf$,
- `min_distinct_bridges`: 2,
- `max_time_diff`: #num[86400] seconds (1 day maximum constraint between sequential hops),
- `max_amount_variation`: 1000 USD (to track value consistency across hops).

The path traversal query exposed exactly _221 high-confidence mixing paths_ inside the dataset. The maximum path length reached _43 sequential hops_, crossing a maximum of _3 different bridges_. Analysis of these mixing vectors, shown in the heatmap in @fig:mixing_heatmap, indicates a heavy blockchain pair concentration, dominated heavily by transitions moving from Base to Arbitrum and within Arbitrum to Arbitrum loops, highlighting where obfuscation efforts concentrate.

#figure(
  image("Images/obfuscating_transactions_heatmap.svg"),
  caption: [Heatmap of the distribution of potential cross-chain mixing paths by source and destination chains.],
  placement: top,
) <fig:mixing_heatmap>

== Community Detection
The evaluation of the community detection algorithms produced the following results:
- _SCC_: _#num[34655]_ strongly connected components were identified, with the largest containing 194 nodes and 337 edges. It had an ADBP of _100.0%_.
- _WCC_: _#num[163027]_ communities were identified, where the largest sub-5,000 node community (limit defined to restrict computational complexity) contained 1339 nodes and 1339 edges. It had an ADBP of _98.238%_ (with 57 communities using at least one non-dominant bridge).
- _Louvain_: _#num[244091]_ communities were identified, where the largest sub-5,000 node community contained 1614 nodes and 7717 edges. It had an ADBP of _93.228%_ (with 194 communities using non-dominant bridges).

Regarding the conductance analysis, the optimal subgraphs yielded a Median Optimal Conductance of _0.208_, requiring the pruning of only _15.25_ peripheral nodes, and _417_ communities met the high-confidence modularity threshold ($Phi < 0.35$). These communities are shown in the scatter plot in @fig:conductance_scc, where the x-axis represents the number of nodes in the optimal subgraph and the y-axis represents the conductance value.

#figure(
  image("Images/optimal_clusters_distribution_scc.svg"),
  caption: [Scatter plot detailing the distribution of optimal communities derived from the PageRank sweep for SCC. The red dashed line represents the high-confidence modularity threshold ($Phi$ < 0.35).],
  placement: top,
) <fig:conductance_scc>

The refined local seed expansion analysis generated _3783_ seed expansions, of which _2493_ produced conductance values below the high-confidence threshold $Phi < 0.35$. The distribution of seed expansion distributed by optimal conductance is shown in @fig:seed_conductance_scc.

#figure(
  image("Images/scc_seed_conductance_distribution.svg"),
  caption: [Bar chart showing the distribution of conductance values for the seed expansions of the top 500 strongly connected components. The red dashed line represents the high-confidence modularity threshold ($Phi$ < 0.35).],
  placement: top,
) <fig:seed_conductance_scc>

== Sybil Node Detection
With the minimum threshold set to 10 distinct senders and 10 distinct receivers and the temporal window set to 1 day, we identified _792_ Fan-in clusters and _10775_ Fan-out clusters. Base was a very common source and target of Sybil activity, as seen in the scatter plot in @fig:fan_in_out_blockchain.

#figure(
  image("Images/fan_in_out_blockchain.png"),
  caption: [Scatter plots of cluster size vs Fan-in and Fan-out financial values for potential Sybil nodes. The x-axis represents the size of the all the distinct senders/receivers for each node, and the y-axis represents the total incoming/outgoing transaction value in USD for each node.],
  placement: top,
) <fig:fan_in_out_blockchain>

== Wash Trading Cycle Detection
After applying the wash trading cycle detection algorithm, we identified several cycles that met the defined parameters. The following parameters were used for the detection:
- `min_cycle_length`: 3 hops
- `max_cycle_length`: 5 hops
- `min_usd_value`: 100 USD
- `max_usd_value_loss`: 5%
- `max_time_interval`: 1 day (24 hours)

The algorithmic sweep captured extensive cyclic structures (limited to 50 cycles due to computational constraints, yielding 3 completely unique cycles), where the average internal volume of detected wash-trading cycles was _#num[60179.02] USD_ and the average execution time was _18.361_ hours. These represent highly automated, complex, long-running cycles that move significant capital across multiple hops.

== Smurfing Detection
The heuristic sweep for smurfing detection was limited to 100 potential smurfing patterns (capped due to computational search limits). Within the flagged smurfing clusters:
- `min_number_of_transactions`: 5
- `time_window_seconds`: 3600 (1 hour)
- `max_coefficient_of_variation`: 0.15
- `min_total_usd`: #num[10000]

Within the flagged smurfing clusters:
- The size of the transaction groups ranged from a minimum of 10 to a maximum of _120_ transfers, with a mean of _22.77_ transactions per cluster.
- Financial volumes were substantial, with the largest isolated cluster moving exactly _15 million USD_. The median smurfing cluster moved _#num[35669.84] USD_, while the mean stood at _#num[248963.02] USD_.
- Smurfing speed was highly rapid: the average time elapsed between the first and last transaction in a cluster was only _27.3 minutes_ (median of _26.4 minutes_).

These metrics highlight that cross-chain smurfing is highly automated, utilizing programmatic scripts to execute dozens of uniform-value transfers within minutes across multiple blockchains.

== Fast Drainage
We found _720_ instances of fast drainage behavior, with a total moved value of _149.58_ million USD by applying the following heuristic parameters:
Doing the analysis with the parameters set to:
- `min_usd_value`: #num[50000] USD
- `min_transaction_count`: 3
- `block_multiplier`: 5

The maximum individual transfer value was _10 million USD_, the mean was _#num[213083.79]_ and the median was _#num[71661.08] USD_. The average time between transfers was _2.65_ seconds and _637_ clusters had no time between transfers. The distribution of these patterns across destination target networks reveals a severe imbalance, visualized in @fig:fast_drainage_blockchain_stats. The premier target for potential fast drainage behavior was _Linea, containing over 600 isolated drainage instances_, followed by _Ethereum with approximately 50 patterns_. This indicates a pronounced architectural or operational preference by malicious drainer networks.

#figure(
  image("Images/fast_drainage_blockchain_stats.png"),
  caption: [Bar charts showing the distribution of potential fast drainage patterns by blockchain and the total moved value in USD for each blockchain.],
  placement: top,
) <fig:fast_drainage_blockchain_stats>

== Fee and Usage Analysis
Regarding the fee analysis, clear differences are shown across bridges. Across has the lowest average source fee and a near-symmetric source/destination fee structure, while Stargate Taxi has the lowest average destination fee. CCTP stands out with a much higher average destination fee than source fee.

To further understand these patterns, we analyzed fee structures at the route level. When fees are broken down by chain pair as seen in @fig:avg_fee_by_chain_pair_and_bridge, CCTP shows notably high destination-side costs on Polygon, Stargate Taxi shows very high source fees for routes originating on Ethereum, and both CCIP and Across also exhibit elevated fees on Ethereum-linked routes compared to other chains. The same route-level view also indicates that CCTP supports fewer chain pairs (out of the analyzed set) than the other protocols.

#figure(
  image("Images/avg_fee_by_chain_pair_and_bridge.png"),
  caption: [Average Fee (in USD) by chain pair for each bridge in the dataset. Outliers have been removed. Rounded to 2 decimal places.],
  placement: top,
) <fig:avg_fee_by_chain_pair_and_bridge>

Usage volume is similarly heterogeneous across protocols. The dataset includes #num[3864421] Across transactions, #num[3291711] Stargate Taxi transactions, #num[592141] CCTP transactions, and #num[11430] CCIP transactions, highlighting a large adoption gap between the two largest bridges and the smaller ones. In total USD moved, Stargate Taxi leads with _#num[10413349757.499273]_, followed by CCTP (_#num[8567499547.37248]_), Across (_#num[5513691572.699947]_) and CCIP (_#num[427714608.21757627]_).

Combining count and value reveals distinct behavioral profiles: Across processes the most transfers, while CCTP carries larger average transfer sizes despite far fewer transactions. Chain-pair concentration further shows that Arbitrum$arrow.long$Base is dominant in Across and also prominent in Stargate Taxi, where Arbitrum$arrow.long$Optimism is another major corridor; CCIP is most concentrated on BNB Chain$arrow.long$Base, and CCTP is centered on Base$arrow.l.r.long$Arbitrum flows. Overall, repeated dominance of Arbitrum-Base routes across multiple bridges shows that this pair is a critical point of focus for cctxs.

= Conclusion
By mapping over 11.28 million transactions, our unsupervised graph analytics exposed the structural characteristics of cross-chain misbehavior. We demonstrated that cross-chain mixing paths can be programmatically traced across dozens of hops, and that synthetic volume inflation is highly concentrated within single-bridge boundaries. Furthermore, topological features successfully isolated automated wash-trading cycles and flagged Linea as a major recipient of phishing drainage flows.

== Summary of Contributions
In this work, we successfully addressed the challenges of tracking and analyzing heterogeneous cctx flows. The key contributions of the InteropPatterns framework are summarized as follows:

- _Resilient Direct Node Ingestion_: We utilized a cctx scraper to directly query blockchain nodes, bypassing web explorers and proprietary APIs.
- _Graph Schema Modeling_: By mapping multi-chain transaction streams into an optimized graph database we resolved the structural bottlenecks of relational databases. This representation enables operations that are crucial for tracking complex behaviors.
- _Unsupervised Multi-Chain Anomaly Detection_: We formulated and validated several novel, unsupervised graph analytics pipelines. Our heuristics systematically isolated complex, coordinated malicious patterns—including 221 cross-chain mixing paths, over #num[34000] volume-inflating communities, Sybil activity, wash trading cycles, and Smurfing clusters—without requiring historical label datasets or supervised model training.
- _Route-Level Economic and Usage Profiling_: Beyond security forensics, this work provides a comprehensive usage and fee analysis of four major bridge protocols. We exposed key operational differences, bridge adoption dynamics and major transaction corridors.

== Limitations
Despite its robust performance, the InteropPatterns framework operates under these key limitations:
- The detection approach in this study is totally unsupervised and heuristic-based, which may lead to false positives.
- This approach does not work in a real-time setting, as it relies on historical data and batch processing.
- Mapping the address-chain pair to a user/wallet, as done here, ignores the fact that a single user may control multiple addresses.
- While Direct Node Access requires highly resilient connection strategies and is very slow due to API rate limits and the sheer volume of data.

== Comparison with Alternative Approaches
InteropPatterns provides a comprehensive analysis of both the economic and security aspects of cctxs using graph-based techniques. Other approaches either analyze using traditional relational databases or focus on machine learning techniques for anomaly detection, which may not capture the complex relationships and patterns in cctxs as effectively as graph-based techniques.

Most of the used algorithms and heuristics in this work are novel applications of existing graph-based techniques to the specific context of cctxs. These algorithms are also faster and more efficient than traditional relational database techniques for analyzing complex relationships and patterns in cctxs.

== Future Work
Future extensions of this work include integrating supervised machine learning classifiers to complement these heuristic baselines and deploying real-time stream processing engines to intercept illicit cctx flows as they hit the mempool.

Further research could explore additional graph-based techniques and algorithms to uncover more insights into the structure and behavior of cctxs, as well as to enhance the detection of illicit activities in this space.
