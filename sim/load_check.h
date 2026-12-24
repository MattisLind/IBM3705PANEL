// Independent channel manifest and scheduled R5 CPU results. Neither drives RTL.
struct LoadCheck {
    struct Step {
        array<unsigned,15> fields;
        vector<unsigned> stores;
    };
    static const vector<Step>& oracle(){
        static const vector<Step> steps=[]{
            vector<Step> result;
            ifstream f("build/load-r5/steps");
            check(bool(f),"missing R5 load trace");
            while(f>>hex>>ws && !f.eof()){
                Step step;
                for(auto &x:step.fields) check(bool(f>>x),"short R5 step");
                unsigned n;
                check(bool(f>>n) && n<=4,"bad R5 stores");
                step.stores.resize(n);
                for(auto &x:step.stores) check(bool(f>>x),"short R5 stores");
                sort(step.stores.begin(),step.stores.end());
                result.push_back(step);
            }
            return result;
        }();
        return steps;
    }
    ifstream manifest;
    Bytes shadow, seen, image;
    vector<unsigned> stores;
    unsigned payload=0, unique=0, steps=0, entry=0, ncp=0, fetch=0;
    bool tracing=false, jumped=false;
    void begin(const Bytes &mem){
        manifest.open("build/load.cw");
        check(bool(manifest),"missing load manifest");
        shadow=mem;
        seen.resize(mem.size());
    }
    unsigned segment=0,capacity=0,destination=0,low=0;
    void cw(unsigned start,unsigned offset,unsigned a,unsigned word){
        unsigned at,addr,h,l;
        check(bool(manifest>>hex>>at>>addr>>h>>l) && at==start && addr==a &&
              h==word && shadow.at(a+2)*256+shadow.at(a+3)==l,"manifest CW");
        segment=offset;
        capacity=(h>>2)&1023;
        destination=((h&3)<<16)|l;
        low=l;
    }
    // Build the logical image in wire order, independent of DMA placement.
    void record(const Bytes &bus,unsigned start,unsigned length){
        if(length==512 || length==128)
            image.insert(image.end(),bus.begin()+start,bus.begin()+start+length);
    }
    void dma(unsigned offset,unsigned address,unsigned b){
        check(offset>=segment && offset-segment<capacity &&
              address==destination+offset-segment,"manifest DMA destination");
        shadow.at(address)=b;
        ++payload;
        if(!seen.at(address)) ++unique;
        seen[address]=1;
    }
    void ram(const Bytes &mem){
        auto bad=mismatch(mem.begin(),mem.end(),shadow.begin());
        if(bad.first!=mem.end()){
            cerr<<hex<<"RAM mismatch at "<<bad.first-mem.begin()<<endl;
            throw runtime_error("R5 RAM divergence");
        }
    }
    template<class Bench> void retire(Bench &b,unsigned io,unsigned value){
        auto &d=b.d;
        if(io==0x177 && value==8 && b.writes && !tracing) tracing=true;
        if(!tracing) return;
        const auto &step=oracle().at(steps++);
        array<unsigned,15> actual{d.pc,d.ir,d.level,d.carry,d.zero};
        for(int i=0;i<8;i++) actual[5+i]=b.reg(i);
        actual[13]=io;
        actual[14]=value;
        for(unsigned i=0;i<actual.size();i++) if(actual[i]!=step.fields[i]){
            cerr<<hex<<"R5 PC "<<step.fields[0]<<" field "<<dec<<i<<hex<<" expected "
                <<step.fields[i]<<" got "<<actual[i]<<endl;
            throw runtime_error("scheduled retirement divergence");
        }
        sort(stores.begin(),stores.end());
        check(stores==step.stores,"R5 CPU stores");
        for(auto w:step.stores) shadow.at(w>>8)=w;
        stores.clear();
        if(d.pc==0x1ff0e){
            check(d.ir==0x2088 && actual[5]==0x13728 && actual[7]==actual[5],"loader exit");
            ram(b.mem);
            check(image.size()==0x13a80 && equal(image.begin(),image.end(),b.mem.begin()),
                  "logical N16A image after relocation");
            check(all_of(b.mem.begin()+image.size(),b.mem.begin()+0x1fe8a,
                         [](unsigned char x){return x==0;}),"free storage clear");
            jumped=true;
        } else if(jumped){
            if(!ncp){
                check(fetch && d.pc==0x13728 && d.ir==0xa820 && actual[5]==0x1374a,"NCP entry");
                entry=b.clocks;
            }
            ++ncp;
        }
        if(io==0x257 && (value&16)) tracing=false;
    }
};
