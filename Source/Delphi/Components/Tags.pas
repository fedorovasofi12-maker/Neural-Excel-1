unit Tags;

interface

const
  //Base tags
  NEURALNETWORK_TAG = 1; //binary
  DATABRIDGE_TAG = 2; //binary

  NEURALNETWORK_XML_TAG = 'neural-network'; //child
  DATABRIDGE_XML_TAG = 'data-bridge'; //child

  //Neural network tags
  NEURALNETWORK_ALPHA_TAG = 1; //double
  NEURALNETWORK_DELTA_CPLS_RP_TAG = 2; //double
  NEURALNETWORK_DELTA_CMIN_RP_TAG = 3; //double
  NEURALNETWORK_USE_DATABRIDGE_TAG = 4; //boolean
  NEURALNETWORK_NEURON_COUNT_TAG = 5; //integer
  NEURALNETWORK_SYNAPSES_WEIGHT_TAG = 6; //double

  NEURALNETWORK_ALPHA_XML_TAG = 'neural-network-alpha'; //double
  NEURALNETWORK_DELTA_CPLS_RP_XML_TAG = 'neural-network-delta-cpls-rp'; //double
  NEURALNETWORK_DELTA_CMIN_RP_XML_TAG = 'neural-network-delta-cmin-rp'; //double
  NEURALNETWORK_USE_DATABRIDGE_XML_TAG = 'neural-network-use-data-bridge'; //boolean
  NEURALNETWORK_NEURON_COUNT_XML_TAG = 'neural-network-neuron-count'; //integer
  NEURALNETWORK_SYNAPSES_WEIGHT_XML_TAG = 'neural-network-synapses-weight'; //double

  //Field tags
  FIELD_ALPHA_TAG = 1; //double
  FIELD_MAX_VALUE_TAG = 2; //double
  FIELD_MIN_VALUE_TAG = 3; //double
  FIELD_FIELD_NAME_TAG = 4; //string
  FIELD_KIND_TAG = 5; //integer
  FIELD_NORM_TYPE_TAG = 6; //integer
  FIELD_DATA_TYPE_TAG = 7; //integer

  FIELD_ALPHA_XML_TAG = 'field-alpha'; //double
  FIELD_MAX_VALUE_XML_TAG = 'field-max-value'; //double
  FIELD_MIN_VALUE_XML_TAG = 'field-min-value'; //double
  FIELD_FIELD_NAME_XML_TAG = 'field-field-name'; //string
  FIELD_KIND_XML_TAG = 'field-kind'; //integer
  FIELD_NORM_TYPE_XML_TAG = 'field-norm-type'; //integer
  FIELD_DATA_TYPE_XML_TAG = 'field-data-type'; //integer

  //DataBridge tags
  DATABRIDGE_FIELD_ITEM_TAG = 1; //binary

  DATABRIDGE_FIELD_ITEM_XML_TAG = 'data-bridge-field-item'; //child

implementation

end.
