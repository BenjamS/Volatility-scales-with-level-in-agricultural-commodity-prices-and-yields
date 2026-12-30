"""Independent export coverage screen, run from repository root."""
import collections, csv, sys
by_item = collections.defaultdict(lambda:collections.defaultdict(set))
labels={}
with open('Data/Trade_CropsLivestock_E_All_Data.csv',newline='',encoding='latin1') as f:
    rows=csv.reader(f)
    header=next(rows)
    years=[header.index(f'Y{i}') for i in range(1991,2025)]
    for row in rows:
        area,_,_,item,cpc,name,element,_,unit=row[:9]
        if int(area)>=5000 or area=='351' or not cpc.lstrip("'").startswith('01'): continue
        if (element,unit) not in [('5910','t'),('5922','1000 USD')]: continue
        labels[item]=name
        if all(float(row[i] or 0)>0 for i in years):
            by_item[item][element].add(area)
sets={i:by_item[i]['5910'] & by_item[i]['5922'] for i in labels}
eligible=[a for a in sets.values() if len(a)>=20]
print(len(sets),len(eligible),sum(map(len,eligible)),len(set.intersection(*eligible)) if eligible else None)
with open(sys.argv[1],'x') as f:
    writer=csv.writer(f)
    writer.writerow(['item','crop','complete_exporters_1991_2024'])
    for item in sorted(sets,key=lambda i:-len(sets[i])):
        writer.writerow([item,labels[item],len(sets[item])])
