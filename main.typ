#import "@preview/charged-ieee:0.1.4": ieee
#import "@preview/zero:0.6.1": num, set-group, set-num, set-round

#show raw: set text(size: 7.5pt)

#set-group(
  size: 3,
  separator: sym.space.thin,
)

#set-num(math: false)

#set-round(mode: "places", precision: 3, pad: false)

// 7759703 transactions
// 3612029 unique nodes
// 24922255485.789276 total USD volume


#show: ieee.with(
  title: [InteropPatterns: A Data-Driven Analysis of Interoperability Protocols and Cross-Chain Transaction Patterns
  ],
  abstract: [
    Decentralized finance (DeFi) has pushed the rapid proliferation of heterogeneous blockchain networks, requiring cross-chain communication protocols to bridge assets and state. However, the lack of standardization and granularity in existing cross-chain metrics makes it highly challenging to track network behavior, transaction flows, and security threats. This paper presents InteropPatterns, a framework to ingest, model, and analyze cross-chain transaction (cctx) patterns using a data-driven graph approach. Bypassing proprietary APIs and data aggregators, InteropPatterns utilizes direct node access to ingest cctxs and map them into a graph database. Using unsupervised graph-analysis techniques (including Strongly and Weakly Connected Components and personalized PageRank conductance sweeps), we systematically identify potentially fraudulent or volume-inflating communities. Using path expansion and other graph-analysis techniques, we evaluate potential security anomalies and isolate candidate clusters that are consistent with Sybil activity, wash trading cycles, smurfing structures, and fast drainer phishing schemes. Modeling the data in a graph database also enabled efficient analysis of fee structures and usage patterns across bridges and blockchains.
    To test the effectiveness of our approach, we ingested over 7.75 million matched cross-chain transactions executed by 3612029 unique nodes, representing 24.92 billion USD in volume across four bridges and eleven blockchains. Our heuristics identified 221 multi-hop mixing paths, 34655 strongly connected components, 792 Fan-in Sybil clusters, 10775 Fan-out Sybil clusters, 3 unique wash trading cycles, 100 smurfing clusters (limited due to computational constraints), and 720 fast drainage patterns.
  ],
  authors: (
    (
      name: "Artur Vasco de Almeida Martins",
      department: [INESC-ID],
      organization: [Instituto Superior Técnico],
      location: [Lisbon, Portugal],
      email: "artur.martins@tecnico.ulisboa.pt",
    ),
    // (
    //   name: "André Augusto",
    //   department: [INESC-ID],
    //   organization: [Instituto Superior Técnico],
    //   location: [Lisbon, Portugal],
    //   email: "andre.augusto@tecnico.ulisboa.pt",
    // ),
    // (
    //   name: "André Vasconcelos",
    //   department: [INESC-ID],
    //   organization: [Instituto Superior Técnico],
    //   location: [Lisbon, Portugal],
    //   email: "andre.vasconcelos@tecnico.ulisboa.pt",
    // ),
    // (
    //   name: "Miguel Correia",
    //   department: [INESC-ID],
    //   organization: [Instituto Superior Técnico],
    //   location: [Lisbon, Portugal],
    //   email: "miguel.p.correia@tecnico.ulisboa.pt",
    // ),
  ),
  index-terms: ("Blockchain", "Interoperability", "Cross-Chain Communication"),
  bibliography: bibliography("refs.bib"),
)

= Introduction
Blockchain networks traditionally operate as isolated silos, lacking built-in mechanisms for cross-chain communication @Li:2023. As the decentralized ecosystem proliferated, interoperability mechanisms (bridges, relays and cross-chain message-passing networks) became vital to move assets and state across distinct networks @Wei:2022, building on early proposals such as Ripple's Interledger Protocol (ILP) @vanGlabbeek2023 and notary frameworks @Haugum:2022. Vitalik Buterin's _Chain Interoperability_ later formalized the structure and needs of these solutions @Wei:2022. However, cross-chain communication has introduced severe systemic risks, with security incidents inflicting over _3 billion USD_ in cumulative losses as of 2024 @Rafael:2024.

Blockchain aggregators fail to provide granular, real-time tracking, and reported metrics such as Total Value Locked (TVL) are frequently inflated by double-counting or multi-hop synthetic transaction rings @Saggese:2025. Cross-chain bridges (solutions that enable interoperability between heterogeneous blockchains) often provide inferior security guarantees @Jakob:2024, which makes them prime targets for adversaries seeking to obfuscate illicit fund flows or manipulate usage metrics.

This paper introduces InteropPatterns, a data engineering and graph analytics solution focused on extracting actionable intelligence directly from raw blockchain events. We investigate how to systematically ingest multi-chain data without third-party dependencies, model heterogeneous flows, and apply unsupervised graph techniques to identify potentially malicious behavior.

To address these challenges, InteropPatterns investigates several critical aspects of the multi-chain landscape, focusing on behaviors that distort market reality or facilitate financial crime. Specifically, we leverage path expansion algorithms and community detection to analyze:
- _Cross-Chain Mixing_: We trace multi-hop sequences used by malicious actors to decouple illicit funds from their origin, a process that exploits bridge usage to bypass traditional tracking @Hu:2024.
- _Artificial TVL and Volume Inflation_: We detect possibly synthetic loops or communities within bridges executed solely to manipulate protocol popularity rankings and farm liquidity incentive programs @Saggese:2025.
- _Market Manipulation Patterns_: We isolate wash trading cycles and smurfing structures, where transactions are programmatically fragmented to mimic organic liquidity or evade threshold-based detection algorithms @Thommandru:2023 @Cong:2023.
- _Coordinated Security Threats_: We identify Sybil clusters and fast drainer exit flows, characterizing the rapid, automated traffic of stolen assets from phishing victims to alternate networks @Iqbal:2021.

Furthermore, we perform a multi-dimensional analysis of bridge economics, evaluating how heterogeneous fee structures across protocols affect transaction routing and user behavior. This allows us to determine if certain protocols are becoming hubs for specific types of activity based on their cost-efficiency trade-offs.

== Summary of Contributions
The key contributions of InteropPatterns are summarized as follows:

// - _Resilient Direct Node Ingestion_: We utilized a cctx scraper to directly query blockchain nodes, bypassing web explorers and proprietary APIs.
- _Graph Schema Modeling_: Mapping multi-chain transaction streams into an optimized graph database resolves the structural bottlenecks of relational databases. This representation enables operations that are crucial for tracking complex behaviors.
- _Unsupervised Multi-Chain Anomaly Detection_: We formulated unsupervised graph analytics pipelines that isolate candidate malicious structures with no historical labels or supervised training: 221 cross-chain mixing paths, over #num[34000] volume-inflating communities (pure SCC), Sybil activity, wash trading cycles and Smurfing clusters.
- _Route-Level Economic and Usage Profiling_: Beyond forensics, we provide a usage and fee analysis of four major bridge protocols, exposing operational differences, adoption dynamics and major transaction corridors.

== Organization of the Paper
The remainder of the paper describes the related work, data collection and graph modeling, data analysis, implementation, evaluation on the _7.75_ million cctxs, and conclusions.

= Related Work
This section reviews the literature on cross-chain datasets and analytical tools that informs the design of InteropPatterns.

_XChainDataGen (XCDG)_ @Andre:2025 is a modular and extensible framework that extracts cross-chain data across 5 bridges and 11 blockchains. While XCDG enables reproducible experiments and highlights critical latency-security trade-offs, its scope is restricted to EVM-compatible networks and lacks any downstream security analytics.

_XChainWatcher_ @Andre:xchainwatcher is a pluggable monitoring framework leveraging a Datalog-based execution engine to enforce cross-chain invariant rules. Although it successfully detected Nomad and Ronin finality violations and attack patterns across an 81K transaction corpus, its rule-modeling process remains highly manual and tightly coupled to specific bridge semantics, limiting its scalability.

_CrossAAD_ @Lin:2025 implements a supervised machine-learning approach to identify abnormal cross-chain accounts. The authors engineered nineteen statistical features on a 425K-transaction corpus from the now-defunct Multichain bridge and used XGBoost classifiers. While achieving robust predictive precision, the study's generalizability is constrained by its focus on a single, deprecated protocol. Similarly, _BlockMAP_ @Cao:2025 presents a real-world corpus of 200K transactions to analyze temporal trends and circular transfers, but is entirely limited to the MAP protocol's single-bridge architecture.

_CrossAlert_ @Hu:2024 is part of the largest measurement study to date, collecting over _80 million_ transactions from 13 bridges using explorers and Go-Ethereum nodes. To detect misbehaviors, they developed _CrossAlert_, a system that integrates token inspection and transaction replay to uncover fake tokens and unmatched transactions. Despite its scale, full simulation is storage-intensive and the framework relies on manual labels and standard heuristics rather than graph-based topological clustering of coordinated behavior.

InteropPatterns differs from these systems in providing a multi-bridge graph representation with unsupervised community detection and structural conductance metrics, which surface coordinated candidates such as wash trading cycles and cross-chain mixing. Direct node access yields a more complete dataset, and graph topology captures multi-hop coordination that static rules or supervised models miss; the trade-off is that the analysis is batch-oriented rather than real-time, and unsupervised, so it can produce false positives.

= Data Collection
InteropPatterns first chose a data collection methodology that guarantees the integrity and granularity of the raw events, as the downstream analysis operates at transaction level.

== Data Retrieval Methodology
Third-party sources were discarded a priori: aggregators, explorer-based scrapers and bridge-specific APIs expose pre-processed, rate-limited views that lack the event-level historical completeness required for forensic tracing, and may omit failed executions or silent state rollbacks @Shankar:2024. InteropPatterns therefore reads raw event logs, transaction receipts and block metadata directly from the canonical ledger through the nodes of the participating blockchains (_Direct Node Access_), at the cost of substantial local storage and a more complex parsing pipeline.

XChainDataGen was used as the ingestion layer at the scope it already supports, providing the block scanning and cross-chain matching; we add no parsing or matching logic of our own. The normalization and graph-ingestion pipelines, the graph schema and the analysis modules were built for this work. Both works therefore share the same EVM-only coverage: the distinction is not the data scope but the analysis layer, since XCDG stops at data generation whereas InteropPatterns turns the corpus into a graph and applies structural analytics to it.

== Graph Modeling
Relational schemas struggle with deep multi-hop traversals because of expensive recursive joins, so the matched transactions are mapped into a graph: each unique address-chain pair is a node and each cctx is a directed edge from source to destination. An address therefore yields one node per chain on which it is active, and entities spanning several chains are not merged. The construction is lossless (each relational row yields one cctx and two nodes) and enables efficient traversal of complex multi-hop paths.

Two modeling decisions matter: the relational dump is taken as the source of truth and no deduplication is applied, so repeated transfers between the same pair of nodes are preserved as distinct edges, both because the matching pipeline is trusted as-is and because repetition is itself analytically relevant (@sec:data_analysis); and where an algorithm requires edge weights, the weight of a cctx is $log_10 ("amount_usd")$, which compresses the heavy-tailed value distribution so that a few large transfers do not dominate a structural metric.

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

The entire pipeline for processing dumps from a relational database, normalizing the data, and importing it into the graph database is shown in @fig:graph_normalization.

#figure(
  image("Images/IntoNeo4j.pdf", width: 65%),
  caption: [Graph Database Normalization Process],
  placement: top,
) <fig:graph_normalization>

= Data Analysis <sec:data_analysis>
The main contribution of this work is the application of graph analytics to cctx data: heuristics that flag patterns of misbehavior, plus analyses of fee structures and usage across bridges and chains.
== Cross-Chain Mixing Heuristics <sec:cross_chain_heuristics>
Malicious entities routinely use multi-hop cross-chain paths to separate illicit funds from their origin. To flag such paths without prior labels, we use a path-expansion query that isolates transaction sequences matching the following criteria:
- _Minimum/Maximum path length_
- _Minimum number of distinct bridges_
- _Maximum time difference between sequential hops_
- _Maximum allowed variance in transaction amounts across hops (in USD)_

Operationally, the query expands the `SENT` relationships from each source node, pruning a branch as soon as the hop count or the elapsed time exceeds the configured bounds, accumulating the bridges and amounts used along each surviving branch, and emitting a path once it has traversed at least two distinct bridges while keeping the transferred values within the amount tolerance.

Each criterion captures a property a deliberate obfuscation chain must have and an ordinary transfer does not: enough hops to break the direct counterparty link between origin and cash-out, more than one bridge to cross trust domains and disrupt any single provider's view, hops close in time to belong to one deliberate sequence, and a value preserved across hops, which distinguishes a chain of transfers from unrelated payments.

== Community Detection and Artificial TVL
To expose artificial volume inflation (synthetic transactions in a closed community, executed to manipulate bridge usage metrics or farm incentives), we apply unsupervised community detection algorithms; since the approach is unsupervised, the choice of algorithm and parameters is critical.

=== Evaluation of Algorithms
Three distinct community detection algorithms are evaluated over the global graph topology, unweighted, since component structure follows from connectivity rather than from transfer value:

- _Weakly Connected Components (WCC)_ groups nodes that are reachable from each other regardless of edge direction @Anderson:1991.
- _Louvain_ is a hierarchical clustering algorithm that optimizes modularity, which measures the density of edges within communities compared to edges between communities @Lu:2015.
- _Strongly Connected Components (SCC)_ identifies subgraphs where a directed path exists between every pair of nodes @Mehlhorn:2017. Because substantial capital is rarely abandoned in transit, artificial volume loops require funds to be cycled back to the originating address or an entity under the same controller, forming closed, directed topological loops.

To measure structural isolation, we compute the Average Dominant Bridge Proportion (ADBP). Let $C$ be the set of evaluated communities, $T_c$ the transactions in community $c$, $B_c$ the unique bridges used in $c$, and $"bridge"(t)$ the bridge of transaction $t$. The dominant-bridge proportion of a community is:
$
  P(c) = ( max_(b in B_c) |{ t in T_c | "bridge"(t) = b }| ) / (|T_c|)
$

Averaging $P(c)$ over all communities gives the ADBP:
$
  "ADBP" = 1 / (|C|) sum_(c in C) P(c)
$ <avg_dominant_bridge_proportion>

=== SCC optimization
To test how well community detection isolates these candidates, we evaluate their structural isolation with a conductance sweep @Andersen:2007: because obfuscation rings limit their exposure to the broader graph, their true communities should exhibit low conductance, keeping the vast majority of their volume internal. We rank the SCCs by size and take the top 500, since the sweep costs one Personalized PageRank computation and one conductance evaluation per candidate and the compute budget is bounded; ranking by size targets the components carrying the most activity. Each candidate is expanded to its immediate 1-hop neighborhood and its nodes are ranked by Personalized PageRank @Brin:1998. One hop suffices because conductance is determined by the boundary of a set: nodes one hop away define that boundary, whereas further nodes add volume from unrelated activity without revealing additional internal structure. The expansion is thus a bounded approximation of the local neighborhood, not an exhaustive search.

The Personalized PageRank update for a node $A$ can be expressed as:
$
  "PR"(A) = (1-d)v_A + d sum_(T in M_A) "PR"(T)/C(T)
$ <page_rank_formula>

\ where $d$ is the damping factor, set to 0.85; $M_A$ is the set of nodes pointing to $A$, and $C(T)$ is the out-degree of node $T$. The personalization vector $v_A$ is defined as $v_A = 1 slash abs(S)$ if node $A$ belongs to our original community core $S$, and $v_A = 0$ otherwise. This ensures that the random walk constantly restarts within the suspected community, keeping the highest scores localized strictly to the relevant neighborhood.

By iteratively calculating the conductance across these clusters, we can plot a profile that reveals the optimal mathematical boundary of each suspected fraudulent community. Conductance ($Phi$) evaluates the proportion of a cluster's transaction volume that leaks outside of its boundaries. For a given set of nodes $S$, the conductance is defined as:
$
  Phi(S) = "Cut"(S) / "Vol"(S)
$ <conductance_formula>

\ where $"Cut"(S)$ is the total weight of the edges with exactly one endpoint in $S$ and the other endpoint outside of $S$, and $"Vol"(S)$ is the total volume (sum of degrees or transaction weights) of all nodes within the set $S$. A strict obfuscation ring isolating its funds will try to minimize this ratio, yielding a low conductance close to $0$.

The cutoff $Phi < 0.35$ is a reporting threshold, not a validated decision boundary: because $"Vol"(S)$ aggregates the weight incident to $S$, it requires at least 65% of a candidate's transaction weight to stay inside the set, stricter than the even split at $Phi = 0.5$. It retains candidates that are clearly majority-isolated while keeping the candidate set large enough to inspect, and matches the observed distribution (median optimal conductance $0.208$).

To further refine the SCC candidate set, we also perform a local seed expansion analysis around the most structurally important nodes of the same top-500 components, once again bounded by the available compute budget. For each strongly connected component, we do the following:
+ Rank nodes by a combined score of weighted degree and cumulative transaction volume
+ Expand the top-ranked seeds to their 1-hop neighborhoods
+ Recompute Personalized PageRank and conductance on these subgraphs

These low-conductance expansions identify tighter and more internally cohesive substructures than the raw SCC cores alone, and therefore provide a practical way to prioritize the most suspicious neighborhoods in an otherwise unsupervised setting. Importantly, this step should be interpreted as a candidate-ranking mechanism rather than a definitive proof of artificial activity: it highlights the SCC neighborhoods that are most structurally isolated and most likely to contain obfuscation behavior, but it does not by itself establish malicious intent.

== Security Analytics
We design heuristics that flag structures compatible with known attack vectors on cross-chain protocols. The following sections detail how each class of candidate is isolated.

=== Sybil Node Detection
Sybil attacks involve a single entity creating an array of nodes to spoof identities or dominate network authority @Iqbal:2021. In the cross-chain context, Sybil behavior is exposed by capturing extreme Fan-in and Fan-out topological patterns. We define the following heuristic parameters to flag potential Sybil nodes:
- _Minimum Distinct Senders/Receivers_
- _Detection Time Interval_ (grouping transactions by day/hour)

These thresholds separate programmatic fan-in/out from organic usage: an ordinary address rarely interacts with ten distinct counterparties through the same bridge in one day, whereas a distributor or collector address does so routinely, which is why the count is paired with a temporal window rather than applied to the full history.

=== Wash Trading Cycle Detection
Wash trading is characterized by high-volume, rapid-succession transactions executed to create an illusion of liquidity or market depth @Cong:2023. We isolate wash trading networks by detecting directional transaction cycles meeting the following parameters:
- _Minimum/Maximum cycle length_
- _Minimum USD value per hop_
- _Maximum USD value loss in percentage_
- _Maximum cycle duration_

The bounds follow the economics of the pattern: to inflate volume a cycle must return to its origin within a few hops while retaining its value net of fees, and automated cycles complete well within a day. A closed transfer cycle is necessary but not sufficient for a trade, since transfers are not trades in themselves; the heuristic therefore only flags cycles whose apparent purpose is to move funds in a loop.

=== Smurfing Detection
Smurfing is a money laundering technique where a large sum of capital is divided into smaller, less conspicuous transactions to evade threshold-based compliance detection @Thommandru:2023. In the cctx environment, smurfing involves routing multiple transactions with uniform amounts from a single origin address to a single destination address within tight temporal windows.

We design a method to isolate potential smurfing behavior based on four heuristics:
- _Minimum Number of Transactions between the same source and destination address pair_
- _Temporal Window between the first and last transfer_
- _Maximum Coefficient of Variation (CV)_
- _Minimum Aggregate Value (in USD)_

Together these describe deliberate splitting rather than ordinary payments: several transfers between the same pair, near-identical amounts (low coefficient of variation), a window short enough to belong to one automated run, and an aggregate large enough that splitting has a purpose.

=== Fast Drainage
A critical threat vector in Web3 involves wallet-draining phishing scripts, where compromised private keys or signatures cause an immediate asset flight. Because drainers seek to evade local network blocklists, they immediately route stolen capital across bridges to alternate networks. We track fast drainage patterns by filtering for large token transfers from a node within a short time window.

We searched using the following heuristic parameters:
- _Minimum Aggregate Value (in USD)_
- _Minimum Transaction Count_
- _Block Time Multiplier_: We have a list of average block times for each network, and we multiply this by a multiplier to set the maximum time window between transactions.

The criteria target fully automated exits: transfers large enough to be worth draining, repeated quickly, within a window expressed as a multiple of each network's average block time, so the criterion adapts to the chain's inter-block interval instead of using one absolute duration.

== Fee and Usage Analysis
Fees affect the cost and efficiency of interoperability protocols and reveal the incentives of their users. We analyze the average source and destination fees per bridge, removing outliers (transactions where $"src_fee_usd" + "dst_fee_usd" > "fee_usd"$, with `NULL` fees treated as 0).

We also break fees down by chain pair to compare route-level structures across bridges and chains.

For usage, we analyze the share of transactions by chain pair per bridge and the total USD volume moved.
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

= Implementation
InteropPatterns is implemented in _Python_ (`marimo`, `Polars`, `ADBC`) and _Neo4j_, whose APOC and Graph Data Science libraries provide community detection, path finding and centrality measurements. Data collection uses the XChainDataGen framework, written in Python.

The dataset comes from a collection spanning June to December 2024 and covering four protocols: Circle CCTP (V1), Chainlink CCIP, Across Protocol and Stargate Finance (Taxi mode). The Stargate Bus configuration is excluded because it batches multiple independent user transfers into one transaction, hiding user-level interactions and blocking granular matching.

The four protocols and eleven networks are inherited from the XChainDataGen collection, and all of them are EVM-compatible. This is a deliberate scope decision: the EVM ecosystem concentrates the largest share of cross-chain volume and the mature tooling (RPC providers, log decoding, ABI registries) required for direct node ingestion, whereas every non-EVM network would require a bespoke parser and matching implementation. Extending the framework to non-EVM networks is left to future work.

The target networks are eleven major blockchains (Ethereum, Avalanche, BNB Chain, Base, Linea, Scroll, Optimism, Arbitrum, Polygon, Ronin and Gnosis), spanning the Ethereum L1, its major rollups (Base, Linea, Scroll, Optimism, Arbitrum) and EVM sidechains (BNB Chain, Avalanche, Polygon, Gnosis, Ronin). Raw data are delivered as PostgreSQL dumps and imported locally with `psql -U` for each bridge.

The finalized graph database consists of _#num[7759703]_ cctxs, transporting a total value of _24.92 billion USD_. Structurally, the network represents _#num[3612029]_ unique nodes linked by _#num[7759703]_ directed relationships.

= Experimental Evaluation
After constructing the graph database and defining the heuristics, we evaluated their effectiveness at flagging candidate instances of cross-chain misbehavior. Parameters were set from domain knowledge, and the resulting patterns were analyzed for anomalies.

These experiments are a proof of work rather than a performance evaluation: the objective is to show that each class of misbehavior leaves a structural signature recoverable at scale from raw node data, and to provide the pipelines that recover it. The counts below therefore enumerate _candidate_ structures satisfying each heuristic over the full dataset; they are not validated detections and should not be read as precision or recall estimates (see Limitations).

These candidates are not part of ordinary bridge usage. Organic activity terminates in economically explicable ways, and no legitimate user has an incentive to (i) route value through three or more hops across at least two bridges while keeping the amount nearly constant, (ii) cycle funds back to the originating node while absorbing fees and price risk, (iii) split a payment into dozens of near-identical transfers within minutes, or (iv) move an address's balance across a bridge seconds after the first withdrawal. Each behavior costs the sender with no plausible benefit, which is why they serve as behavioral signatures of obfuscation, incentive farming and automated exit. This reasoning motivates the heuristics but does not replace ground truth, and a supervised classifier would not close the gap: trained on the same sparse, unverifiable labels, it would inherit exactly the limitation it is meant to remove.

== Cross-Chain Mixing
The following heuristic parameters isolate potential obfuscation behavior:
- `min_hops`: 3,
- `max_hops`: $inf$,
- `min_distinct_bridges`: 2,
- `max_time_diff`: #num[86400] seconds (1 day maximum constraint between sequential hops),
- `max_amount_variation`: 1000 USD (to track value consistency across hops).

These values follow the reasoning in @sec:cross_chain_heuristics: three hops is the shortest length that introduces an intermediate address, two bridges the smallest number that leaves a single trust domain, one day covers typical settlement latency while excluding dormant funds, and 1000 USD tolerates fee and price drift across stable-value transfers without admitting unrelated amounts.

The query exposed exactly _221 heuristically confident mixing paths_. The longest comprised _43 sequential hops_ across a maximum of _3 different bridges_. The heatmap in @fig:mixing_heatmap shows a strong concentration on specific blockchain pairs, dominated by Base to Arbitrum transfers and Arbitrum-internal loops.

#figure(
  image("Images/obfuscating_transactions_heatmap.svg"),
  caption: [Heatmap of the distribution of potential cross-chain mixing paths by source and destination chains.],
  placement: top,
) <fig:mixing_heatmap>

Using multiple bridges in sequence increases the difficulty of tracing such activities, as reflected in the detected multi-hop paths. However, these findings are based on the defined heuristic and may not capture all potential mixing paths.

== Community Detection
The evaluation of the community detection algorithms produced the following results:
- _SCC_: _#num[34655]_ components, the largest with 194 nodes and 337 edges and an ADBP of _100.0%_ (all nodes use a single bridge).
- _WCC_: _#num[163027]_ communities, the largest sub-5,000-node community (limit set for computational complexity) with 1339 nodes and 1339 edges and an ADBP of _98.238%_ (57 communities use at least one non-dominant bridge).
- _Louvain_: _#num[244091]_ communities, the largest sub-5,000-node community with 1614 nodes and 7717 edges and an ADBP of _93.228%_ (194 communities use non-dominant bridges).

The optimal subgraphs yielded a median optimal conductance of _0.208_, pruning only _15.25_ peripheral nodes, and _417_ communities met the heuristic isolation threshold ($Phi < 0.35$); @fig:conductance_scc plots them by number of nodes (x-axis) against conductance (y-axis).

#figure(
  image("Images/optimal_clusters_distribution_scc.svg"),
  caption: [Scatter plot detailing the distribution of optimal communities derived from the PageRank sweep for SCC. The red dashed line represents the heuristic isolation threshold ($Phi$ < 0.35).],
  placement: top,
) <fig:conductance_scc>

The refined local seed expansion analysis generated _3783_ seed expansions, of which _2493_ produced conductance values below the heuristic isolation threshold $Phi < 0.35$. The distribution of seed expansions by optimal conductance is shown in @fig:seed_conductance_scc.

#figure(
  image("Images/scc_seed_conductance_distribution.svg"),
  caption: [Bar chart showing the distribution of conductance values for the seed expansions of the top 500 strongly connected components. The red dashed line represents the heuristic isolation threshold ($Phi$ < 0.35).],
  placement: top,
) <fig:seed_conductance_scc>

Ultimately, the presence of thousands of isolated communities exhibiting 100% Average Dominant Bridge Proportion and low conductance suggests that a significant portion of bridge volume may be synthetic and can be used to manipulate TVL and usage metrics.

== Sybil Node Detection
With a minimum of 10 distinct senders/receivers within a 1-day window, we identified _792_ Fan-in and _10775_ Fan-out cluster instances. Base was a common source and target of this activity (@fig:fan_in_out_blockchain).

#figure(
  image("Images/fan_in_out_blockchain.png"),
  caption: [Scatter plots of cluster size vs Fan-in and Fan-out financial values for potential Sybil nodes. The x-axis represents the size of the all the distinct senders/receivers for each node, and the y-axis represents the total incoming/outgoing transaction value in USD for each node.],
  placement: top,
) <fig:fan_in_out_blockchain>

The number of clusters indicates highly coordinated, programmatic entities, and the far greater number of Fan-out than Fan-in clusters suggests more fragmentation of outgoing than incoming transactions.

== Wash Trading Cycle Detection
The wash trading detection used the following parameters:
- `min_cycle_length`: 3 hops
- `max_cycle_length`: 5 hops
- `min_usd_value`: 100 USD
- `max_usd_value_loss`: 5%
- `max_time_interval`: 1 day (24 hours)

The algorithmic sweep captured extensive cycles (limited to 50 cycles due to computational constraints, yielding 3 completely unique cycles), where the average internal volume of the flagged cycles was _#num[60179.02] USD_ and the average execution time was _#num[18.361]_ hours. These figures are consistent with highly automated, complex, long-running cycles that move significant capital across multiple hops.

This suggests that cycles with these characteristics typically involve significant amounts of money, which is consistent with the goal of creating the illusion of high trading volume and activity.

== Smurfing Detection
The smurfing sweep was capped at 100 candidates due to computational search limits, with the following parameters:
- `min_number_of_transactions`: 5
- `time_window_seconds`: 3600 (1 hour)
- `max_coefficient_of_variation`: 0.15
- `min_total_usd`: #num[10000]

Within the flagged smurfing clusters:
- The size of the transaction groups ranged from a minimum of 10 to a maximum of _120_ transfers, with a mean of _22.77_ transactions per cluster.
- Financial volumes were substantial, with the largest isolated cluster moving exactly _15 million USD_. The median smurfing cluster moved _#num[35669.84] USD_, while the mean stood at _#num[248963.02] USD_.
- Smurfing speed was rapid: the average time elapsed between the first and last transaction in a cluster was only _27.3 minutes_ (median of _26.4 minutes_).

These metrics point to highly automated smurfing: scripts executing dozens of uniform-value transfers within minutes across multiple blockchains, moving significant sums.

== Fast Drainage
We flagged _720_ candidate instances of fast drainage behavior, with a total moved value of _149.58_ million USD, by applying the following parameters:
- `min_usd_value`: #num[50000] USD
- `min_transaction_count`: 3
- `block_multiplier`: 5

The maximum individual transfer was _10 million USD_ (mean _#num[213083.79]_, median _#num[71661.08]_ USD) and the average time between transfers was _2.65_ seconds, with _637_ clusters showing no measurable delay. The destination distribution is imbalanced (@fig:fast_drainage_blockchain_stats): _Linea_ concentrated over 600 candidate instances, followed by _Ethereum with approximately 50 patterns_.

#figure(
  image("Images/fast_drainage_blockchain_stats.png"),
  caption: [Bar charts showing the distribution of potential fast drainage patterns by blockchain and the total moved value in USD for each blockchain.],
  placement: top,
) <fig:fast_drainage_blockchain_stats>

The reduced time between transfers is consistent with the goal of wallet drainers to quickly drain funds from a user's wallet before they notice.

== Fee and Usage Analysis
The fee analysis reveals clear differences among bridges. Across has the lowest average source fee and a near-symmetric source/destination fee structure, while Stargate Taxi has the lowest average destination fee. CCTP stands out with a much higher average destination fee than source fee.

Breaking fees down by chain pair shows notably high destination-side costs on Polygon for CCTP, very high source fees on Ethereum-originating routes for Stargate Taxi, and elevated Ethereum-linked fees for CCIP and Across; CCTP also supports fewer chain pairs than the other protocols.

// #figure(
//   image("Images/avg_fee_by_chain_pair_and_bridge.png"),
//   caption: [Average Fee (in USD) by chain pair for each bridge in the dataset. Outliers have been removed. Rounded to 2 decimal places.],
//   placement: top,
// ) <fig:avg_fee_by_chain_pair_and_bridge>

Volume is similarly heterogeneous: #num[3864421] Across transactions, #num[3291711] Stargate Taxi, #num[592141] CCTP and #num[11430] CCIP, a large adoption gap between the two largest bridges and the smaller ones. In total USD moved, Stargate Taxi leads with _#num[10413349757.499273]_, followed by CCTP (_#num[8567499547.37248]_), Across (_#num[5513691572.699947]_) and CCIP (_#num[427714608.21757627]_).

Combining count and value reveals distinct behaviors: Across processes the most transfers, while CCTP carries larger average transfer sizes despite far fewer transactions. Chain-pair concentration further shows that Arbitrum$arrow.long$Base is dominant in Across and also prominent in Stargate Taxi, where Arbitrum$arrow.long$Optimism is another major corridor; CCIP is most concentrated on BNB Chain$arrow.long$Base, and CCTP is centered on Base$arrow.l.r.long$Arbitrum flows. Overall, repeated dominance of Arbitrum-Base routes across multiple bridges shows that this pair is a critical point of focus for cctxs.

= Conclusion
By mapping over 7.75 million transactions, our unsupervised graph analytics surfaced structural patterns consistent with cross-chain misbehavior: multi-hop mixing chains traced across dozens of hops, volume inflation candidates concentrated within single-bridge boundaries, cycles consistent with automated wash trading, and Linea as the dominant destination of fast drainage candidates.

Stakeholders such as DeFi analysts, regulators, security researchers and Web3 developers can use InteropPatterns to inspect cross-chain transaction patterns, potential security threats and the economic dynamics of interoperability protocols.

== Limitations
The framework operates under the following key limitations:
- _Unvalidated detections_: The approach is unsupervised and heuristic-based, so every count enumerates _candidate_ structures rather than confirmed misbehavior. Ground truth is scarce, as existing labels are vendor-maintained and of unverifiable quality, and adjudicating multi-hop, multi-bridge candidates by hand is feasible but bounded: a few hundred inspected candidates against tens of thousands of flags cannot yield statistically meaningful detection metrics.
- _Uncalibrated thresholds_: The parameters encode domain knowledge and common sense rather than a calibration; without ground truth there is no objective function to tune against, so a sensitivity analysis would describe an analyst's tolerance for noise rather than accuracy. A limited sweep can report how counts respond to thresholds, not which setting is closer to the truth.
- _No comparable baseline_: The related systems target different bridges, protocols and time windows, and their label sets are largely unavailable, so their reported detection figures are not directly comparable to ours; a like-for-like comparison would require reimplementing each method on this dataset, which we leave to future work.
- This approach does not work in a real-time setting, as it relies on historical data and batch processing.
- Mapping each address-chain pair to a single user or wallet, as done here, ignores the fact that a single user may control multiple addresses.
- Direct Node Access requires highly resilient connection strategies and can be time-consuming because of API rate limits and the sheer volume of data.

== Future Work
Future work includes integrating supervised classifiers to complement these heuristics, deploying real-time stream processing to intercept cctx flows at the mempool, building an independently validated ground-truth corpus, which we consider the key enabler for quantitative evaluation of detectors such as InteropPatterns, and extending the framework to non-EVM networks, each of which would require a bespoke parser and matching implementation. We also intend to add a sensitivity analysis over the main parameters and a manual adjudication of a representative candidate sample, which we expect to characterise the robustness of the counts rather than to yield validated detection metrics. Additional graph techniques could provide further insight into cctx structure and detection.
